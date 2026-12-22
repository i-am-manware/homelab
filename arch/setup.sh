#!/usr/bin/env bash
# Homelab setup for Arch Linux. Run with:  bash arch/setup.sh
source "$(dirname "${BASH_SOURCE[0]}")/../common.sh"

SAMBA_SERVICES=(smb)

install_packages() {
  command -v pacman >/dev/null || die "This is the Arch script. On Ubuntu, run: bash ubuntu/setup.sh"
  local packages=(docker docker-compose curl avahi iproute2)
  [[ $WANT_SAMBA == 0 ]] || packages+=(samba)
  [[ $WANT_TAILSCALE == 0 ]] || packages+=(tailscale)
  # Arch must be fully updated while installing, or things break
  sudo pacman -Syu --needed --noconfirm "${packages[@]}"

  # After a kernel update, Docker cannot start until you reboot
  if compgen -G "/usr/lib/modules/*/vmlinuz" >/dev/null && [[ ! -d /usr/lib/modules/$(uname -r) ]]; then
    warn "Your system kernel was just updated."
    die "Restart the computer, then run this script again."
  fi
}

install_tailscale() { :; }  # already installed by pacman above

main
