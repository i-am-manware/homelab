#!/usr/bin/env bash
# Homelab setup for Ubuntu. Run with:  bash ubuntu/setup.sh
source "$(dirname "${BASH_SOURCE[0]}")/../common.sh"

SAMBA_SERVICES=(smbd)

install_packages() {
  command -v apt-get >/dev/null || die "This is the Ubuntu script. On Arch, run: bash arch/setup.sh"
  sudo apt-get update
  sudo apt-get upgrade -y
  sudo apt-get install -y curl ca-certificates avahi-daemon iproute2
  [[ $WANT_SAMBA == 0 ]] || sudo apt-get install -y samba
  if ! command -v docker >/dev/null || ! sudo docker compose version >/dev/null 2>&1; then
    local installer
    installer=$(mktemp)
    curl -fsSL https://get.docker.com -o "$installer"
    sudo sh "$installer"
    rm -f "$installer"
  fi
}

install_tailscale() {
  command -v tailscale >/dev/null || curl -fsSL https://tailscale.com/install.sh | sh
}

main
