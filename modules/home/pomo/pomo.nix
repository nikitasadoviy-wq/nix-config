{ pkgs, ... }:
let
  pomo = pkgs.callPackage ./package.nix { };
in
{
  home.packages = [ pomo ];

  xdg.configFile."pomo/pomo.yaml".source = ./pomo.yaml;
  xdg.configFile."pomo/pomo.png".source = ./pomo.png;
}
