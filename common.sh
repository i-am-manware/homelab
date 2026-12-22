#!/usr/bin/env bash
# Shared steps for ubuntu/setup.sh and arch/setup.sh. Do not run this file directly.

set -Eeuo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LAB="$HOME/homelab"
USER=${USER:-$(id -un)}
ALL_APPS=(homepage nextcloud immich navidrome jellyfin pihole)

say()  { printf '\n\033[1;32m==> %s\033[0m\n' "$*"; }
note() { printf '    %s\n' "$*"; }
warn() { printf '\033[1;33m!!  %s\033[0m\n' "$*"; }
die()  { printf '\033[1;31mERROR: %s\033[0m\n' "$*" >&2; exit 1; }

trap 'die "Something failed on line $LINENO of ${BASH_SOURCE[0]##*/}. Read the message above, fix it, then run the script again. It is safe to re-run."' ERR

# ask "Question?" Y|N  -> succeeds for yes
ask() {
  local reply hint="[Y/n]"
  [[ $2 == N ]] && hint="[y/N]"
  read -r -p "$1 $hint " reply || true
  reply=${reply:-$2}
  [[ $reply == [Yy]* ]]
}

random_password() { od -An -N24 -tx1 /dev/urandom | tr -d ' \n'; }

lan_ip() { ip -4 route get 1.1.1.1 2>/dev/null | awk '{for (i=1;i<NF;i++) if ($i=="src") print $(i+1)}'; }

has_app() { [[ ",$APPS," == *",$1,"* ]]; }

compose() { sudo docker compose --project-directory "$LAB" "$@"; }

check_system() {
  [[ $EUID -ne 0 ]] || die "Run this as your normal user, without sudo. It asks for your password when needed."
  [[ $(uname -m) == x86_64 ]] || die "This script supports 64-bit Intel/AMD computers only."
  command -v systemctl >/dev/null || die "This script needs a system that uses systemd."
  say "Welcome to the homelab setup"
  note "You may be asked for your computer password now."
  sudo -v
  # Keep sudo awake during long downloads
  ( while sleep 60; do sudo -n -v 2>/dev/null || exit; kill -0 $$ 2>/dev/null || exit; done ) &
  SUDO_PID=$!
  trap 'kill "$SUDO_PID" 2>/dev/null || true' EXIT
}

ask_questions() {
  say "A few questions first (press Enter to accept the answer in CAPITALS)"

  APPS=""
  local saved_password=""
  if [[ -f $LAB/.env ]]; then
    note "Found an earlier setup, so your old password and app choices are kept."
    APPS=$(sed -n 's/^COMPOSE_PROFILES=//p' "$LAB/.env")
    saved_password=$(sed -n "s/^APP_PASSWORD='\(.*\)'$/\1/p" "$LAB/.env")
  else
    local app
    if ask "Install ALL apps (${ALL_APPS[*]})?" Y; then
      APPS=$(IFS=,; echo "${ALL_APPS[*]}")
    else
      for app in "${ALL_APPS[@]}"; do
        if ask "  Install $app?" Y; then APPS+="${APPS:+,}$app"; fi
      done
      [[ -n $APPS ]] || die "You did not pick any app."
    fi
  fi

  WANT_SAMBA=0; WANT_TAILSCALE=0; WANT_RENAME=0; WANT_AWAKE=0; APP_PASSWORD=${saved_password:-}
  if ask "Set up Samba (open your server's folders from Windows or Mac)?" Y; then WANT_SAMBA=1; fi
  if ask "Set up Tailscale (use your apps from anywhere)?" Y; then WANT_TAILSCALE=1; fi
  if [[ $(uname -n) != homelab ]] && ask "Rename this computer to 'homelab' (so you can open http://homelab.local)?" Y; then WANT_RENAME=1; fi
  if ask "Stop this computer from sleeping, even with the lid closed (needed for a server)?" Y; then WANT_AWAKE=1; fi

  if [[ -z $APP_PASSWORD ]]; then
    local again
    note "Choose one password for Nextcloud, Pi-hole and Samba."
    note "At least 8 characters. Nothing shows while you type. That is normal."
    while true; do
      read -r -s -p "Password: " APP_PASSWORD; echo
      read -r -s -p "Type it again: " again; echo
      if [[ ${#APP_PASSWORD} -lt 8 ]]; then warn "Too short."
      elif [[ $APP_PASSWORD == *"'"* ]]; then warn "Please do not use the ' character."
      elif [[ $APP_PASSWORD != "$again" ]]; then warn "They did not match."
      else break; fi
    done
  fi
}

prepare_computer() {
  if [[ $WANT_RENAME == 1 ]]; then
    say "Renaming this computer to 'homelab'"
    if sudo hostnamectl set-hostname homelab; then
      if grep -q '^127\.0\.1\.1' /etc/hosts; then
        # Written this way because /etc/hosts cannot always be replaced, only rewritten
        local hosts; hosts=$(sed 's/^127\.0\.1\.1.*/127.0.1.1 homelab/' /etc/hosts)
        printf '%s\n' "$hosts" | sudo tee /etc/hosts >/dev/null
      else
        echo '127.0.1.1 homelab' | sudo tee -a /etc/hosts >/dev/null
      fi
    else
      warn "Could not rename this computer. Carrying on with the old name."
      WANT_RENAME=0
    fi
  fi
  if [[ $WANT_AWAKE == 1 ]]; then
    say "Turning off sleep"
    sudo mkdir -p /etc/systemd/logind.conf.d
    printf '[Login]\nHandleLidSwitch=ignore\nHandleLidSwitchExternalPower=ignore\nHandleLidSwitchDocked=ignore\n' |
      sudo tee /etc/systemd/logind.conf.d/homelab.conf >/dev/null
    sudo systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target
  fi
  sudo systemctl enable --now avahi-daemon || warn "Could not start avahi. homelab.local may not work; the IP address still will."
  [[ $WANT_RENAME == 0 ]] || sudo systemctl restart avahi-daemon || true
}

create_files() {
  say "Creating your folders in $LAB"
  mkdir -p "$LAB"/{homepage,shared} "$LAB"/media/{movies,tvshows,music} \
    "$LAB"/data/{navidrome,pihole} "$LAB"/data/jellyfin/{config,cache} \
    "$LAB"/data/nextcloud/{html,db} "$LAB"/data/immich/{library,postgres,cache}

  if [[ -f $LAB/docker-compose.yml ]] && ! cmp -s "$REPO_DIR/docker-compose.yml" "$LAB/docker-compose.yml"; then
    cp "$LAB/docker-compose.yml" "$LAB/docker-compose.yml.backup"
    note "Your old docker-compose.yml was saved as docker-compose.yml.backup"
  fi
  cp "$REPO_DIR/docker-compose.yml" "$LAB/docker-compose.yml"

  if [[ ! -f $LAB/.env ]]; then
    local tz
    tz=$(timedatectl show -p Timezone --value 2>/dev/null || true)
    (
      umask 077
      cat > "$LAB/.env" <<EOF
APP_PASSWORD='$APP_PASSWORD'
NEXTCLOUD_DB_PASSWORD=$(random_password)
IMMICH_DB_PASSWORD=$(random_password)
SERVER_NAME=$(uname -n)
TZ=${tz:-Etc/UTC}
PUID=$(id -u)
PGID=$(id -g)
COMPOSE_PROFILES=$APPS
EOF
    )
  fi

  cp -n "$REPO_DIR/homepage/settings.yaml" "$REPO_DIR/homepage/custom.js" "$LAB/homepage/" 2>/dev/null || true
  if [[ ! -f $LAB/homepage/services.yaml ]]; then
    # Keep only the links for apps you chose
    awk -v apps=",$APPS," '
      /^    - / { name=tolower($2); sub(/:$/,"",name); gsub(/-/,"",name); keep=index(apps, "," name ",") }
      /^- / || keep' "$REPO_DIR/homepage/services.yaml" > "$LAB/homepage/services.yaml"
  fi
}

# Ubuntu (and some Arch setups) already use port 53, which Pi-hole needs
free_port_53() {
  has_app pihole || return 0
  systemctl is-active --quiet systemd-resolved || return 0
  say "Freeing port 53 for Pi-hole"
  sudo mkdir -p /etc/systemd/resolved.conf.d
  printf '[Resolve]\nDNSStubListener=no\n' | sudo tee /etc/systemd/resolved.conf.d/homelab.conf >/dev/null
  sudo ln -sf /run/systemd/resolve/resolv.conf /etc/resolv.conf || warn "Could not update /etc/resolv.conf"
  sudo systemctl restart systemd-resolved
}

start_apps() {
  say "Downloading your apps. This is several GB, so go get a snack."
  compose pull
  free_port_53
  say "Starting your apps"
  compose up -d
}

setup_samba() {
  [[ $WANT_SAMBA == 1 ]] || return 0
  say "Setting up Samba"
  if [[ ! -f /etc/samba/smb.conf ]]; then
    sudo mkdir -p /etc/samba
    printf '[global]\n   workgroup = WORKGROUP\n   server role = standalone server\n' |
      sudo tee /etc/samba/smb.conf >/dev/null
  fi
  # Remove our old block, then add a fresh one
  sudo sed -i '/^# >>> homelab >>>$/,/^# <<< homelab <<<$/d' /etc/samba/smb.conf
  sudo tee -a /etc/samba/smb.conf >/dev/null <<EOF
# >>> homelab >>>
[media]
   path = $LAB/media
   read only = no
   valid users = $USER
   force user = $USER

[shared]
   path = $LAB/shared
   read only = no
   valid users = $USER
   force user = $USER
# <<< homelab <<<
EOF
  printf '%s\n%s\n' "$APP_PASSWORD" "$APP_PASSWORD" | sudo smbpasswd -s -a "$USER"
  sudo systemctl enable "${SAMBA_SERVICES[@]}"
  sudo systemctl restart "${SAMBA_SERVICES[@]}"
  if command -v ufw >/dev/null && sudo ufw status | grep -q 'Status: active'; then
    sudo ufw allow 445/tcp
    sudo ufw allow 5353/udp
  fi
}

setup_tailscale() {
  [[ $WANT_TAILSCALE == 1 ]] || return 0
  say "Setting up Tailscale"
  install_tailscale
  sudo systemctl enable --now tailscaled
  if tailscale ip -4 >/dev/null 2>&1; then
    note "Tailscale is already connected."
  else
    note "A link will appear. Open it, sign in, and come back here."
    sudo tailscale up --accept-dns=false || warn "Tailscale is not connected yet. Later, run: sudo tailscale up --accept-dns=false"
  fi
}

summary() {
  local ip ts file="$LAB/MY-HOMELAB.txt"
  ip=$(lan_ip); ip=${ip:-YOUR-SERVER-IP}
  ts=$(tailscale ip -4 2>/dev/null | head -n1 || true)
  {
    echo "YOUR HOMELAB"
    echo
    echo "Open these from any device on the same Wi-Fi:"
    has_app homepage  && echo "  Home page  http://$ip:3000"
    has_app nextcloud && echo "  Nextcloud  http://$ip:8080        (username: admin)"
    has_app immich    && echo "  Immich     http://$ip:2283        (create your account on first visit)"
    has_app jellyfin  && echo "  Jellyfin   http://$ip:8096        (create your account on first visit)"
    has_app navidrome && echo "  Navidrome  http://$ip:4533        (create your account on first visit)"
    has_app pihole    && echo "  Pi-hole    http://$ip:8081/admin"
    echo
    echo "You can also use http://$(uname -n).local:PORT instead of the IP address."
    [[ $WANT_SAMBA == 1 ]] && { echo; echo "Shared folders: \\\\$ip\\media and \\\\$ip\\shared (username: $USER)"; }
    [[ -n $ts ]] && { echo; echo "Away from home, with Tailscale on: replace $ip with $ts"; }
    echo
    echo "Your files and settings are in: $LAB"
    echo "Next: reserve this IP in your router (see docs/router-fixed-ip.md)."
  } > "$file" || true
  say "All done!"
  cat "$file"
  echo
  note "This message is saved in $file"
  note "Apps can take 2 to 5 minutes to be ready the first time."
  [[ $WANT_AWAKE == 0 ]] || note "Restart the computer once so the sleep settings apply."
}

main() {
  check_system
  ask_questions
  say "Installing the tools (Docker, Samba and friends)"
  install_packages
  sudo systemctl enable --now docker
  prepare_computer
  create_files
  start_apps
  setup_samba
  setup_tailscale
  summary
}
