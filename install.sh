#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="/etc/nixos"
cd "$SCRIPT_DIR"

if [[ "${EUID}" -eq 0 ]]; then
  echo "Do not run this installer as root. Run it as your regular user."
  exit 1
fi

if ! command -v whiptail >/dev/null 2>&1; then
  echo "whiptail is missing; starting the installer with newt from nix-shell..."
  exec nix-shell -p newt --run "bash '$SCRIPT_DIR/install.sh'"
fi

if [[ ! -f "$CONFIG_DIR/hardware-configuration.nix" ]]; then
  whiptail --title "Nikituch installer" --msgbox \
    "$CONFIG_DIR/hardware-configuration.nix was not found. Install NixOS first, then run this installer." 10 64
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

The rice will be copied to $CONFIG_DIR, the generated hardware configuration will be installed for this host, and NixOS will build from $CONFIG_DIR."

if ! whiptail --title "Review installation" --yesno "$summary" 18 72; then
  exit 0
fi

mkdir -p "$HOME/Music" "$HOME/Documents" "$HOME/Pictures/wallpapers/others"

echo "Copying Nikituch configuration to $CONFIG_DIR..."
sudo mkdir -p "$CONFIG_DIR"
if [[ "$SCRIPT_DIR" != "$CONFIG_DIR" ]]; then
  tar --exclude='./.git' -C "$SCRIPT_DIR" -cf - . |
    sudo tar --no-same-owner -xf - -C "$CONFIG_DIR"
fi

# Keep the installed configuration root-owned and readable, but not writable,
# by the regular user. Shell scripts remain executable.
sudo chown -R root:root "$CONFIG_DIR"
sudo find "$CONFIG_DIR" -type d -exec chmod 755 {} +
sudo find "$CONFIG_DIR" -type f -exec chmod 644 {} +
sudo find "$CONFIG_DIR" -type f \( -name '*.sh' -o -name 'install.sh' \) -exec chmod 755 {} +

HARDWARE_TARGET="$CONFIG_DIR/hosts/$HOST/hardware-configuration.nix"
HARDWARE_BACKUP="$(mktemp)"
cp "$HARDWARE_TARGET" "$HARDWARE_BACKUP"
INSTALL_SUCCEEDED="0"

restore_hardware_config() {
  if [[ "$INSTALL_SUCCEEDED" != "1" ]]; then
    sudo cp "$HARDWARE_BACKUP" "$HARDWARE_TARGET"
    echo "Installation failed; restored the previous $HARDWARE_TARGET." >&2
  fi
  rm -f "$HARDWARE_BACKUP"
}
trap restore_hardware_config EXIT

sudo cp "$CONFIG_DIR/hardware-configuration.nix" "$HARDWARE_TARGET"

copy_wallpapers() {
  local source_dir="$1"
  local wallpaper
  [[ -d "$source_dir" ]] || return 0

  for wallpaper in "$source_dir"/*; do
    [[ -f "$wallpaper" ]] || continue
    cp -n -- "$wallpaper" "$HOME/Pictures/wallpapers/others/"
  done
}

copy_wallpapers "$CONFIG_DIR/wallpapers/otherWallpaper/gruvbox"
copy_wallpapers "$CONFIG_DIR/wallpapers/otherWallpaper/nixos"
ln -sfn "$CONFIG_DIR/wallpapers/wallpaper.png" "$HOME/Pictures/wallpapers/wallpaper"

echo "Building Nikituch for host '$HOST' from $CONFIG_DIR..."
sudo env \
  NIXOS_USERNAME="$username" \
  DISABLE_ASEPRITE="$DISABLE_ASEPRITE" \
  NIKITUCH_FAST_INSTALL="$FAST_INSTALL" \
  NIKITUCH_NVIDIA_MODE="$NVIDIA_MODE" \
  NIKITUCH_VM_SSH_PUBLIC_KEY="$VM_SSH_PUBLIC_KEY" \
  nixos-rebuild switch --impure --flake "$CONFIG_DIR#$HOST"

INSTALL_SUCCEEDED="1"
echo "Nikituch was built and activated successfully. Reboot when convenient."
