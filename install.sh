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
    "proprietary" "Proprietary module (built for selected kernel)" \
    "open" "Open kernel module" 3>&1 1>&2 2>&3)" || exit 0
fi

if [[ "$NVIDIA_MODE" != "open" && "$NVIDIA_MODE" != "proprietary" ]]; then
  echo "Invalid NVIDIA module selection: $NVIDIA_MODE" >&2
  exit 1
fi

VM_SSH_PUBLIC_KEY=""
if [[ "$HOST" == "vm" && -f "$HOME/.ssh/id_ed25519.pub" ]]; then
  VM_SSH_PUBLIC_KEY="$(<"$HOME/.ssh/id_ed25519.pub")"
  if [[ "$VM_SSH_PUBLIC_KEY" != ssh-ed25519\ * ]]; then
    whiptail --title "Invalid SSH key" --msgbox \
      "The installer found ~/.ssh/id_ed25519.pub, but it is not an Ed25519 public key. VM SSH will not be configured." 10 68
    VM_SSH_PUBLIC_KEY=""
  fi
fi

ask_yes_no() {
  local title="$1"
  local message="$2"
  local height="$3"
  local width="$4"
  local status=0

  whiptail --title "$title" --yesno "$message" "$height" "$width" --defaultno || status=$?

  case "$status" in
    0) return 0 ;;
    1) return 1 ;;
    *) exit 0 ;;
  esac
}

DISABLE_ASEPRITE="0"
if ask_yes_no "Aseprite" \
  "Aseprite is enabled by default. Disable it to skip its package during this build?" 10 64; then
  DISABLE_ASEPRITE="1"
fi

FAST_INSTALL="0"
if ask_yes_no "Fast install" \
  "Use the minimal profile? It skips optional applications and large package groups to reduce downloads and build time. You can install them later." 11 68; then
  FAST_INSTALL="1"
fi

summary="Username: $username
Host profile: $HOST
NVIDIA kernel module: $([[ "$NVIDIA_MODE" == "open" ]] && echo Open || echo Proprietary)
VM SSH: $([[ -n "$VM_SSH_PUBLIC_KEY" ]] && echo "Enabled (Ed25519 key)" || echo "Disabled (no Ed25519 key)")
Aseprite: $([[ "$DISABLE_ASEPRITE" == "1" ]] && echo Disabled || echo Enabled)
Fast profile: $([[ "$FAST_INSTALL" == "1" ]] && echo Enabled || echo Disabled)

The installer will copy the hardware configuration and run nixos-rebuild switch."

if ! whiptail --title "Review installation" --yesno "$summary" 16 68; then
  exit 0
fi

mkdir -p "$HOME/Music" "$HOME/Documents" "$HOME/Pictures/wallpapers/others"

HARDWARE_CONFIG="hosts/$HOST/hardware-configuration.nix"
HARDWARE_BACKUP="$(mktemp)"
cp "$HARDWARE_CONFIG" "$HARDWARE_BACKUP"
INSTALL_SUCCEEDED="0"

restore_hardware_config() {
  if [[ "$INSTALL_SUCCEEDED" != "1" ]]; then
    cp "$HARDWARE_BACKUP" "$HARDWARE_CONFIG"
    echo "Installation failed; restored the previous $HARDWARE_CONFIG." >&2
  fi
  rm -f "$HARDWARE_BACKUP"
}
trap restore_hardware_config EXIT

cp /etc/nixos/hardware-configuration.nix "$HARDWARE_CONFIG"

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
  NIKITUCH_VM_SSH_PUBLIC_KEY="$VM_SSH_PUBLIC_KEY" \
  nixos-rebuild switch --impure --flake ".#$HOST"

INSTALL_SUCCEEDED="1"
echo "Nikituch was built and activated successfully. Reboot when convenient."
