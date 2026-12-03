<h1 align="center">
   <img src="./.github/assets/logo/nixos-logo.png" width="100px" /> 
   <br>
      Nikituch's Flake
   <br>
      <img src="./.github/assets/pallet/pallet-0.png" width="600px" /> 
            <img src="https://img.shields.io/github/repo-size/nikitasadoviy-wq/nix-config?color=B16286&labelColor=282828&style=for-the-badge&logo=github&logoColor=B16286">
         </a>
         <a = href="https://nixos.org">
            <img src="https://img.shields.io/badge/NixOS-unstable-blue.svg?style=for-the-badge&labelColor=282828&logo=NixOS&logoColor=458588&color=458588">
         </a>
         <a href="https://github.com/nikitasadoviy-wq/nix-config/blob/main/LICENSE">
            <img src="https://img.shields.io/static/v1.svg?style=for-the-badge&label=License&message=GPL-3.0-only&colorA=282828&colorB=98971A&logo=unlicense&logoColor=98971A&"/>
         </a>
      </div>
      <br>
   </div>
</h1>

### 🖼️ Gallery

<p align="center">
   <img src="./.github/assets/screenshots/1.png" style="margin-bottom: 15px;"/> <br>
   <img src="./.github/assets/screenshots/2.png" style="margin-bottom: 15px;"/> <br>
   <img src="./.github/assets/screenshots/3.png" style="margin-bottom: 15px;"/> <br>
   <img src="./.github/assets/screenshots/4.png" style="margin-bottom: 15px;"/> <br>
   Screenshots last updated <b>2025-12-25</b>
</p>

<details>
<summary>
   Waybar (EXPAND)
</summary>
   <img src="./.github/assets/screenshots/waybar.png" style="margin-bottom: 15px;" /> <br>
</details>
<details>
<summary>
   Hyprlock (EXPAND)
</summary>
   <img src="./.github/assets/screenshots/hyprlock.png" style="margin-bottom: 15px;" /> <br>
</details>
<details>
<summary>
   Power menu (EXPAND)
</summary>
   <img src="./.github/assets/screenshots/power_menu.png" style="margin-bottom: 15px;" /> <br>
</details>
<details>
<summary>
   Launcher (EXPAND)
</summary>
   <img src="./.github/assets/screenshots/launcher.png" style="margin-bottom: 15px;" /> <br>
</details>
<details>
<summary>
   Wallpapers picker (EXPAND)
</summary>
   <img src="./.github/assets/screenshots/wallpaper_picker.png" style="margin-bottom: 15px;" /> <br>
</details>
<details>
<summary>
   Notification (EXPAND)
</summary>
   <img src="./.github/assets/screenshots/notification.png" style="margin-bottom: 15px;" /> <br>
</details>
<details>
<summary>
   Notification center (EXPAND)
</summary>
   <img src="./.github/assets/screenshots/notification_center.png" style="margin-bottom: 15px;" /> <br>
</details>

You can find my previous Catppuccin rice [here](https://github.com/nikitasadoviy-wq/nix-config/tree/catppuccin) (outdated).

# 🗃️ Overview

> [!IMPORTANT]
> This is my **personal** NixOS configuration, shared for reference and inspiration.
>
> **Please be aware:**
> - This configuration is constantly evolving - expect breaking changes
> - Features may be partially implemented or broken
> - I provide **no guarantees** of stability
>
> **Before using any part of this configuration:**
> 1. Review the code thoroughly
> 2. Understand what each module does
> 3. And adapt it to your specific needs

## 📚 Layout

-   [flake.nix](flake.nix) Base of the configuration
-   [hosts](hosts) Per-host configurations that contain machine specific configurations
    - [desktop](hosts/desktop/) Desktop specific configuration
    - [laptop](hosts/laptop/) Laptop specific configuration
    - [vm](hosts/vm/) VM specific configuration
-   [modules](modules) Modularized NixOS configurations
    -   [core](modules/core/) Core NixOS configuration, including optional Secure Boot support
    -   [homes](modules/home/) My [Home-Manager](https://github.com/nix-community/home-manager) configuration
-   [pkgs](pkgs) Custom packages build from source
-   [scripts](scripts) Custom shell scripts
-   [wallpapers](wallpapers/) Wallpapers collection

## 🧩 Hardware profiles

Hardware-specific settings are separated from the shared core:

- **Laptop:** AMD CPU microcode, AMD iGPU + NVIDIA PRIME Render Offload, laptop power management.
- **Desktop:** AMD CPU + AMDGPU profile for the planned Ryzen/Radeon system. Regenerate its hardware configuration on the actual machine before installation.
- **VM:** generic virtual graphics; no physical GPU vendor driver is loaded.

The laptop PRIME profile currently uses the PCI bus IDs recorded for the IdeaPad Gaming 3 (AMD iGPU `PCI:6:0:0`, NVIDIA dGPU `PCI:1:0:0`). Verify them with `lspci -D | grep -E 'VGA|3D|Display'` if hardware changes.

### Optional Secure Boot

Secure Boot support is implemented in [`modules/core/secure-boot.nix`](./modules/core/secure-boot.nix) and uses the native NixOS Limine integration. It is **disabled by default** and does not enroll firmware keys automatically.

To enable it for one host, add this to that host's `default.nix` (for example, `hosts/laptop/default.nix`):

```nix
nikituch.security.secureBoot.enable = true;
```

The module installs `sbctl`, enables Limine's Secure Boot integration, and explicitly enables Limine TPM measured-boot measurements. It also enables Limine's configuration checksum and file-integrity checks through the NixOS module.

#### Initial setup

Secure Boot key enrollment is machine-specific. Read the [NixOS Limine Secure Boot guide](https://wiki.nixos.org/wiki/Limine) and your device's firmware documentation before changing firmware settings.

1. Boot NixOS in UEFI mode and make sure Secure Boot is currently disabled.
2. Generate a local key set: `sudo sbctl create-keys`.
3. Enter UEFI Setup Mode using the firmware's documented procedure. Avoid clearing unrelated firmware databases or revocation lists.
4. Enroll the local keys while retaining Microsoft and firmware-provided certificates where needed: `sudo sbctl enroll-keys --microsoft --firmware-builtin`.
5. Enable the option in the selected host and rebuild: `sudo nixos-rebuild switch --flake .#laptop` (replace `laptop` with the selected host).
6. Check the signatures with `sudo sbctl verify`. Only after the required Limine EFI binary is reported as signed, enable Secure Boot in firmware and reboot.
7. Verify the resulting state with `bootctl status` (the Secure Boot status is useful even when systemd-boot is not installed).

Keep a NixOS recovery USB available and do not enable firmware enforcement before the signed bootloader has been installed. Firmware menus differ between devices; these steps are not a substitute for the device-specific instructions.

> [!IMPORTANT]
> Enabling Secure Boot here does **not** make a NixOS installation automatically compatible with EAC Linux v2. Epic requires a key from its recognized-key list, a kernel and any loaded out-of-tree modules signed by a recognized key, TPM 2.0, Secure Boot, measured boot, IOMMU, kernel lockdown integrity mode, disabled kexec, and active BPF LSM. Limine's kernel/initrd hash verification is not the same as a recognized kernel signature. Locally generated `sbctl` keys are not automatically recognized by Epic. The gaming specialisation below configures several kernel-side prerequisites, but it does not solve key recognition or the NVIDIA module signing requirement. See [Epic's EAC Linux v2 requirements](https://onlineservices.epicgames.com/news/introducing-easy-anti-cheat-linux-v2).

### Gaming boot specialisation

On physical hosts, Limine exposes a `gaming` specialisation beneath each NixOS generation. The normal entry remains the default and continues to use the Zen kernel; selecting `gaming` switches to the standard NixOS kernel and enables the configured kernel lockdown, AMD IOMMU, BPF LSM, and kexec protections. The VM host does not receive this entry.

This is a **standard-kernel gaming profile, not an EAC-certified profile**. The laptop's proprietary NVIDIA kernel module is built locally and is not signed with an Epic-recognized key, and the current local Secure Boot key is not automatically trusted by Epic. TPM 2.0 and firmware Secure Boot/IOMMU settings also need to be verified on the actual machine. Do not assume EAC Linux v2 will accept this profile until the signing chain and all eight requirements have been validated.

## 🛠️ System Components & Applications

| Component | Software |
| --- | :---: |
| **Bootloader**              | [Limine][Limine] |
| **Login Manager**            | [greetd][greetd] + [tuigreet][tuigreet] |
| **Window Manager**          | [Hyprland][Hyprland] |
| **Bar**                     | [Waybar][Waybar] |
| **Application Launcher**    | [Rofi][Rofi] |
| **Notification Daemon**     | [swaync][swaync] |
| **Terminal Emulator**       | [Kitty][kitty] |
| **Shell**                   | [zsh][zsh] + [powerlevel10k][powerlevel10k] |
| **Text Editor**             | [VSCodium][VSCodium] + [Neovim][Neovim] |
| **network management tool** | [NetworkManager][NetworkManager] + [network-manager-applet][network-manager-applet] |
| **System resource monitor** | [Btop][Btop] |
| **File Manager**            | [superfile][superfile] |
| **Fonts**                   | [Maple Mono][Maple Mono] |
| **Color Scheme**            | [Gruvbox Dark Hard][Gruvbox] |
| **GTK theme**               | [Colloid gtk theme][Colloid gtk theme] |
| **Cursor**                  | [Bibata-Modern-Ice][Bibata-Modern-Ice] |
| **Icons**                   | [Papirus-Dark][Papirus-Dark] |
| **Lockscreen**              | [Hyprlock][Hyprlock] |
| **Image Viewer**            | [imv][imv] |
| **Media Player**            | [mpv][mpv] |
| **Music Player**            | [audacious][audacious] |
| **Screenshot Software**     | [grimblast][grimblast] |
| **Screen Recording**        | [wf-recorder][wf-recorder] + [OBS][OBS] |
| **Clipboard**               | [wl-clip-persist][wl-clip-persist] |
| **Color Picker**            | [hyprpicker][hyprpicker] |


## 📝 Shell aliases

Shell aliases are defined in two places. You can find git related aliases in [`git.nix`](./modules/home/git.nix), and all the others in [`zsh_alias.nix`](./modules/home/zsh/zsh_alias.nix).

Some notable ones that can help you are:

| Alias | Command | Purpose |
|-------|---------|---------|
| `nft` | `nh-notify nh os test`   | Test configuration changes without modifying the bootloader |
| `nfs` | `nh-notify nh os switch` | Rebuild and activate the new system configuration |
| `nfu` | `nh-notify nh os switch --update` | Update all flake inputs and rebuild/activate the new configuration (system update) |
| `ns`  | `nom-shell --run zsh` | Enter a nix shell |
| `nd`  | `nom develop --command zsh` | Enter a development environment from a `flake.nix` file |
| `nb`  | `nom build` | Build packages exported by a flake |
| `nc`  | `nh-notify nh clean all --keep 5` | Clean up old Nix generations, keeping only the 5 most recent |
| `nsearch` | `nh search` | Search nixpkgs for available packages |

## 🛠️ Custom Scripts

All of the scripts are in the [`./scripts/scripts/`](./scripts/scripts/) folder and are exported as packages in [`./scripts/scripts.nix`](./scripts/scripts.nix).

Shell scripts are automatically discovered and exported as standalone packages. The package name becomes the script base name without its extension (i.e., `ascii.sh` will become the `ascii` command).

**Note:** Scripts must have names that end with `.sh` and be tracked by git to be automatically detected.
 
**Since scripts are exposed as packages, you can**:
- Run them directly from the terminal (e.g., `ascii`)
- Bind them to keybindings (see [binds.nix](./modules/home/hyprland/binds.nix) for examples)
- Call them from other scripts or automation tools

**To add your own script**:
1. Add a new `.sh` file to `./scripts/scripts/`
2. Ensure it's executable (chmod +x)
3. Add it to git (git add `./scripts/scripts/<name>.sh`)
4. Rebuild your configuration (`nfs` or `nft`)
5. The script will be automatically available as a command

**Location:** [`./scripts/`](./scripts/)

```
scripts/
├── scripts/            # All shell scripts are here
│   └── <script>.sh
└── scripts.nix         # Automatic scripts packaging
```

### Steam NVIDIA Offload

On the hybrid NVIDIA laptop, the `steam-offload` command manages per-game Steam launch options. Close Steam before changing its configuration.

```bash
steam-offload list
steam-offload enable APPID
steam-offload disable APPID
steam-offload show APPID
```

The command creates a timestamped backup of `localconfig.vdf` before editing. It prefixes the selected game's existing launch options with `nvidia-offload`; it is intended for the NVIDIA PRIME laptop profile, not the AMD-only desktop.

## ⌨️ Keybinds

Keybindings are defined in [`binds.nix`](./modules/home/hyprland/binds.nix). 

**Quick access:** Press `$mod F1` to view all keybinds.

Here are some of the main keybinds:

| Category | Key Examples | Purpose |
|----------|--------------|---------|
| **Navigation** | `$mod + 0-9/arrow keys` | workspace & window navigation |
| **Applications** | `$mod + return/d/b/e` | terminal, launcher, browser, file manager |
| **Window Control** | `$mod + q/f/space` | close, fullscreen, float windows |
| **Media & Tools** | `Print`, `$mod + c/w` | screenshots, color picker, wallpaper picker |
| **System** | `$mod + escape/shift escape` | lockscreen, power menu |

# 🚀 Installation

> [!CAUTION]
> This is a **personal** configuration. Use at your own risk. I am not responsible for any issues that may arise from using this setup. Always review and adapt the configuration to your needs before installation.

> [!WARNING]
> **VM Usage Notice:** Hyprland does **not** officially support virtual machines. While it often works, you may encounter graphical issues, performance problems, or complete incompatibility depending on your VM configuration.
>
> If you wish to test this configuration in a VM, please review Hyprland's [VM guide](https://wiki.hypr.land/Getting-Started/Master-Tutorial/#vm) for setup recommendations and known limitations.

### Installation Steps

#### 1. **Install NixOS**
First, install NixOS using any [graphical ISO](https://nixos.org/download.html#nixos-iso).

*Tested with the GNOME installer using the "No desktop" option*

#### 2. **Clone the Repository**

```bash
nix-shell -p git
git clone https://github.com/nikitasadoviy-wq/nix-config
cd nix-config
```

The recommended location is `$HOME/nix-config` (the `cdnix` shell alias uses this path). Run the installer from the repository root.

#### 3. **Run the Install Script**

> [!TIP]
> As it is better to know what a script does before running it, you are advised to read and understand it. You can find the install script [here](./install.sh)

```bash
./install.sh
```

The `install.sh` script asks for your Linux username and target hardware profile (laptop, desktop, or VM). It also lets you disable Aseprite and choose a minimal **Fast Install** profile, which skips optional applications and larger package groups to reduce downloads and build time. The script copies your hardware configuration, then runs `nixos-rebuild switch` with the required impure environment variables. Run `install.sh` from the repository root after completing a standard NixOS installation.

The installation phase can take quite some time depending on your machine.

#### 4. **Reboot**
After the installation completes, reboot your system. If the installation was successful, you should be greeted by Hyprlock.

#### 5. **Post Install**

Some manual configuration is still required:

- **Browser**: Configure your browser extensions, settings, etc. (for now, all browser configuration is done manually)
- **Aseprite Themes**: Import themes from aseprite [themes folder](./modules/home/aseprite/themes/)

# 👥 Credits

This fork is based on [Frost-Phoenix/nixos-config](https://github.com/Frost-Phoenix/nixos-config), originally created and maintained by [Frost-Phoenix](https://github.com/Frost-Phoenix). Thanks for the original configuration and the work behind it.

Other dotfiles that I ~~copied~~ learned from:

- Nix Flakes
  - [nomadics9/NixOS-Flake](https://github.com/nomadics9/NixOS-Flake): This is where I start my nixos / hyprland journey.
  - [samiulbasirfahim/Flakes](https://github.com/samiulbasirfahim/Flakes): General flake / files structure
  - [justinlime/dotfiles](https://github.com/justinlime/dotfiles): Mainly waybar (old design)
  - [skiletro/nixfiles](https://github.com/skiletro/nixfiles): Vscodium config (that prevent it to crash)
  - [fufexan/dotfiles](https://github.com/fufexan/dotfiles)
  - [tluijken/.dotfiles](https://github.com/tluijken/.dotfiles): base rofi config
  - [mrh/dotfiles](https://codeberg.org/mrh/dotfiles): base waybar config

- README
  - [ryan4yin/nix-config](https://github.com/ryan4yin/nix-config)
  - [NotAShelf/nyx](https://github.com/NotAShelf/nyx)
  - [sioodmy/dotfiles](https://github.com/sioodmy/dotfiles)
  - [Ruixi-rebirth/flakes](https://github.com/Ruixi-rebirth/flakes)

- And many others I probably forgot to mention.

# 📜 License

This project is licensed under the **GNU General Public License v3.0 only (GPL-3.0-only)** - see the [LICENSE](./LICENSE) file for details.

The original configuration by Frost-Phoenix is credited above. Its original MIT license notice is preserved in [`LICENSES/MIT-Frost-Phoenix.txt`](./LICENSES/MIT-Frost-Phoenix.txt).

<!-- # ✨ Stars History

<p align="center"><img src="https://api.star-history.com/svg?repos=nikitasadoviy-wq/nix-config&type=Timeline&theme=dark" /></p> -->

<p align="center"><img src="https://raw.githubusercontent.com/catppuccin/catppuccin/main/assets/footers/gray0_ctp_on_line.svg?sanitize=true" /></p>

<!-- end of page, send back to the top -->

<div align="right">
  <a href="#readme">Back to the Top</a>
</div>

<!-- Links -->

[Limine]: https://github.com/limine-bootloader/limine
[greetd]: https://github.com/kennylevinsen/greetd
[tuigreet]: https://github.com/apognu/tuigreet
[Hyprland]: https://github.com/hyprwm/Hyprland
[kitty]: https://github.com/kovidgoyal/kitty
[Ghostty]: https://ghostty.org/
[powerlevel10k]: https://github.com/romkatv/powerlevel10k
[Waybar]: https://github.com/Alexays/Waybar
[Rofi]: https://github.com/davatorium/rofi
[Btop]: https://github.com/aristocratos/btop
[nemo]: https://github.com/linuxmint/nemo/
[zsh]: https://ohmyz.sh/
[Hyprlock]: https://github.com/hyprwm/hyprlock
[audacious]: https://audacious-media-player.org/
[mpv]: https://github.com/mpv-player/mpv
[VSCodium]:https://vscodium.com/
[Neovim]: https://github.com/neovim/neovim
[grimblast]: https://github.com/hyprwm/contrib
[imv]: https://sr.ht/~exec64/imv/
[swaync]: https://github.com/ErikReider/SwayNotificationCenter
[Maple Mono]: https://github.com/subframe7536/maple-font
[NetworkManager]: https://wiki.gnome.org/Projects/NetworkManager
[network-manager-applet]: https://gitlab.gnome.org/GNOME/network-manager-applet/
[wl-clip-persist]: https://github.com/Linus789/wl-clip-persist
[wf-recorder]: https://github.com/ammen99/wf-recorder
[hyprpicker]: https://github.com/hyprwm/hyprpicker
[Gruvbox]: https://github.com/morhetz/gruvbox
[Papirus-Dark]: https://github.com/PapirusDevelopmentTeam/papirus-icon-theme
[Bibata-Modern-Ice]: https://www.gnome-look.org/p/1197198
[Colloid gtk theme]: https://github.com/vinceliuice/Colloid-gtk-theme
[OBS]: https://obsproject.com/
[superfile]: https://github.com/yorukot/superfile
