#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

if [[ "${EUID}" -eq 0 ]]; then
  echo "Do not run this installer as root. Run it as your regular user."
  exit 1
fi

if ! command -v whiptail >/dev/null 2>&1; then
  echo "whiptail is missing; starting the installer with newt from nix-shell..."
  exec nix-shell -p newt --run "bash '$SCRIPT_DIR/install.sh'"
fi

if [[ ! -f /etc/nixos/hardware-configuration.nix ]]; then
  whiptail --title "Nikituch installer" --msgbox \
    "/etc/nixos/hardware-configuration.nix was not found. Install NixOS first, then run this installer." 10 64
  exit 1
fi

default_username="${USER:-nikituch}"
while true; do
  username="$(whiptail --title "Nikituch — user" \
    --inputbox "Choose the Linux username:" 9 56 "$default_username" 3>&1 1>&2 2>&3)" || exit 0

  if [[ "$username" =~ ^[a-z][a-z0-9_-]{0,31}$ ]]; then
    break
  fi

  whiptail --title "Invalid username" --msgbox \
    "Use 1–32 characters: lowercase letters, digits, underscore or hyphen. The first character must be a letter." 10 64
done

HOST="$(whiptail --title "Nikituch — host" --radiolist \
  "Choose the target hardware profile:" 13 64 3 \
  "laptop" "Laptop profile" ON \
  "desktop" "Desktop PC" OFF \
  "vm" "Virtual machine" OFF 3>&1 1>&2 2>&3)" || exit 0

if [[ "$HOST" != "laptop" && "$HOST" != "desktop" && "$HOST" != "vm" ]]; then
  echo "Invalid host selection: $HOST" >&2
  exit 1
fi

NVIDIA_MODE="proprietary"
if [[ "$HOST" == "laptop" ]]; then
  NVIDIA_MODE="$(whiptail --title "NVIDIA kernel module" --menu \
    "Choose the NVIDIA kernel module for the hybrid laptop profile. Both variants are built against the selected NixOS kernel." 14 76 2 \
    "proprietary" "Proprietary module (DKMS-style Nix build)" \
    "open" "Open kernel module" 3>&1 1>&2 2>&3)" || exit 0
fi

if [[ "$NVIDIA_MODE" != "open" && "$NVIDIA_MODE" != "proprietary" ]]; then
  echo "Invalid NVIDIA module selection: $NVIDIA_MODE" >&2
  exit 1
fi

DISABLE_ASEPRITE="0"
if whiptail --title "Aseprite" --yesno \
  "Aseprite is enabled by default. Disable it to skip its package during this build?" 10 64 --defaultno; then
  DISABLE_ASEPRITE="1"
fi

FAST_INSTALL="0"
if whiptail --title "Fast install" --yesno \
  "Use the minimal profile? It skips optional applications and large package groups to reduce downloads and build time. You can install them later." 11 68 --defaultno; then
  FAST_INSTALL="1"
fi

summary="Username: $username
Host profile: $HOST
NVIDIA kernel module: $([[ "$NVIDIA_MODE" == "open" ]] && echo Open || echo Proprietary)
Aseprite: $([[ "$DISABLE_ASEPRITE" == "1" ]] && echo Disabled || echo Enabled)
Fast profile: $([[ "$FAST_INSTALL" == "1" ]] && echo Enabled || echo Disabled)

The installer will copy the hardware configuration and run nixos-rebuild switch."

if ! whiptail --title "Review installation" --yesno "$summary" 16 68; then
  exit 0
fi

mkdir -p "$HOME/Music" "$HOME/Documents" "$HOME/Pictures/wallpapers/others"

if [[ "$HOST" != "vm" ]]; then
  cp /etc/nixos/hardware-configuration.nix "hosts/$HOST/hardware-configuration.nix"
else
  cp /etc/nixos/hardware-configuration.nix "hosts/vm/hardware-configuration.nix"
fi

if [[ -d wallpapers/otherWallpaper/gruvbox ]]; then
  cp -n wallpapers/otherWallpaper/gruvbox/* "$HOME/Pictures/wallpapers/others/" 2>/dev/null || true
fi
if [[ -d wallpapers/otherWallpaper/nixos ]]; then
  cp -n wallpapers/otherWallpaper/nixos/* "$HOME/Pictures/wallpapers/others/" 2>/dev/null || true
fi
ln -sfn "$SCRIPT_DIR/wallpapers/wallpaper.png" "$HOME/Pictures/wallpapers/wallpaper"

echo "Building Nikituch for host '$HOST'..."
sudo env \
  NIXOS_USERNAME="$username" \
  DISABLE_ASEPRITE="$DISABLE_ASEPRITE" \
  NIKITUCH_FAST_INSTALL="$FAST_INSTALL" \
  NIKITUCH_NVIDIA_MODE="$NVIDIA_MODE" \
  nixos-rebuild switch --impure --flake ".#$HOST"

echo "Nikituch was built and activated successfully. Reboot when convenient."
