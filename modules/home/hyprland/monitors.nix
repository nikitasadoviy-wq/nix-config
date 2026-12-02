{ host ? "desktop", pkgs, ... }:
{
  wayland.windowManager.hyprland = {
    extraConfig = ''
      source = ~/.config/hypr/monitors.conf
      source = ~/.config/hypr/workspaces.conf
    '';
  };

  # Prefer the virtual display's native mode in VMware. Keep physical hosts
  # free to configure their own monitor rules.
  home.file.".config/hypr/monitors.conf".text =
    if host == "vm" then ''
      # VMware SVGA: use the preferred mode and let Hyprland place it automatically.
      monitor = , preferred, auto, 1
    '' else ''
      # Add monitor rules here, for example:
      # monitor = , preferred, auto, 1
    '';

  home.file.".config/hypr/workspaces.conf".text = ''
    # Add workspace rules here.
  '';

  home.packages = with pkgs; [
    nwg-displays
  ];
}
