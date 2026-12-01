# Secure Boot (Limine)

This configuration uses the native NixOS Limine Secure Boot integration and
`sbctl`. Secure Boot is **disabled by default** until the machine's keys have
been prepared and enrolled.

## Enable it declaratively

Set this option in the host configuration:

```nix
nikituch.boot.secureBoot.enable = true;
```

The module maps this option to
`boot.loader.limine.secureBoot.enable` and makes `sbctl` available in the
system environment. NixOS signs the Limine EFI executable during bootloader
installation and maintains the kernel hashes used by Limine's Secure Boot
verification.

## One-time machine preparation

1. Confirm that the machine boots in UEFI mode and that Limine is the active
   bootloader.
2. Before enabling the option, create a backup of important data and make sure
   you have a working recovery path (for example, a NixOS installation USB).
3. Generate keys as root:

   ```sh
   sudo sbctl create-keys
   ```

4. Follow the device manufacturer's instructions to enter UEFI Setup Mode.
   Firmware menus differ. Do not clear or replace existing platform keys unless
   you understand the consequences for the machine and its other operating
   systems.
5. Enroll the keys. The following preserves compatibility with Microsoft-signed
   boot components and firmware-provided certificates:

   ```sh
   sudo sbctl enroll-keys --microsoft --firmware-builtin
   ```

6. Enable `nikituch.boot.secureBoot.enable = true;`, then build and activate the
   configuration:

   ```sh
   sudo nixos-rebuild switch --flake .#laptop
   ```

   Replace `laptop` with the actual flake host name.
7. Reboot. If the firmware requires it, enable Secure Boot in its setup menu.

## Verify

Run:

```sh
sudo sbctl status
bootctl status
```

The second command can report firmware Secure Boot state even when systemd-boot
is not installed.

## Disable

Set `nikituch.boot.secureBoot.enable = false;` and rebuild. This disables the
NixOS Limine signing integration; it does **not** delete keys or change UEFI
firmware settings. Disable Secure Boot in firmware separately only if you
actually need to.

## Important

- The option is opt-in and defaults to `false`.
- Key generation and enrollment are deliberately not automated by this module.
- Keep the private keys in `/var/lib/sbctl` protected and backed up securely.
- Firmware setup and key enrollment are device-specific. Do not proceed if the
  firmware's key-management options are unclear.
