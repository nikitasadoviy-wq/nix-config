{ pkgs, ... }:
{
  programs.hyprland = {
    enable = true;

    # Make Home Manager's per-user application profile available to
    # systemd-launched GUI applications and desktop integrations.
    systemd.setPath.enable = true;
  };

  xdg.portal = {
    enable = true;

    config = {
      common.default = [ "gtk" ];
      hyprland.default = [
        "gtk"
        "hyprland"
      ];
    };

    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
  };
}
