{ pkgs, ... }:
{
  programs = {
    steam = {
      enable = true;

      gamescopeSession.enable = true;

      extraCompatPackages = [ pkgs.proton-ge-bin ];
    };

    gamescope = {
      enable = true;
      capSysNice = true;
      args = [
        "--rt"
        "--expose-wayland"
      ];
    };
  };

  # Steam udev rules and device permissions for common gaming hardware.
  hardware.steam-hardware.enable = true;
}
