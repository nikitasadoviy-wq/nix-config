{ ... }:
{
  imports = [
    ./hyprland.nix
    ./exec-once.nix
    ./eac-profile-guard.nix
    ./monitors.nix
    ./settings.nix
    ./binds.nix
    ./windowrules.nix
    ./hyprlock.nix
    ./hypridle.nix
    ./variables.nix
  ];
}
