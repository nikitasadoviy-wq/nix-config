{ pkgs, inputs, ... }:
let
  system = pkgs.stdenv.hostPlatform.system;
  superfile = inputs.superfile.packages.${system}.default;
in
{
  home.packages = [ superfile ];

  xdg.configFile."superfile/config.toml".source = ./config.toml;

  # Expose the terminal file manager in Rofi's desktop-entry mode.
  xdg.dataFile."applications/superfile.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Superfile
    Comment=Terminal file manager
    Exec=kitty --title=Superfile spf
    Icon=utilities-terminal
    Terminal=false
    Categories=System;FileManager;Utility;
    StartupNotify=false
  '';
}
