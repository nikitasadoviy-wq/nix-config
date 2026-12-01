{ config, lib, pkgs, ... }:

let
  cfg = config.nikituch.boot.secureBoot;
in
{
  options.nikituch.boot.secureBoot.enable = lib.mkEnableOption
    "UEFI Secure Boot support for the Limine bootloader";

  config = {
    # Keep sbctl available while Secure Boot is disabled so keys can be
    # created and enrolled before enabling the signed Limine installation.
    environment.systemPackages = [ pkgs.sbctl ];

    boot.loader.limine.secureBoot.enable = cfg.enable;

    assertions = [
      {
        assertion = !cfg.enable || config.boot.loader.limine.enable;
        message = "nikituch.boot.secureBoot.enable requires boot.loader.limine.enable.";
      }
    ];
  };
}
