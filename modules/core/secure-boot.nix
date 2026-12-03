{ config, lib, pkgs, ... }:

let
  cfg = config.nikituch.security.secureBoot;
in
{
  options.nikituch.security.secureBoot.enable = lib.mkEnableOption
    "UEFI Secure Boot support for the Limine bootloader";

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ pkgs.sbctl ];

    boot.loader.limine.secureBoot.enable = true;

    # Limine records the boot configuration, kernel and initrd in the TPM
    # event log when firmware exposes the UEFI TCG2 measurement protocol.
    boot.loader.limine.extraConfig = lib.mkAfter ''
      measured_boot: yes
    '';
  };
}
