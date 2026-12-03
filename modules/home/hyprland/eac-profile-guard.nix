{ lib, pkgs, ... }:
let
  eacProfileGuard = pkgs.writeScriptBin "eac-profile-guard" (
    builtins.readFile ../../../scripts/scripts/eac-profile-guard.sh
  );
in
{
  # Run the guard only inside the Hyprland session. Keep it in dry-run mode
  # until EAC process detection has been verified on the target machine.
  systemd.user.services.eac-profile-guard = {
    Unit = {
      Description = "EAC Profile Guard";
      Documentation = "https://github.com/nikitasadoviy-wq/nix-config";
      After = [ "hyprland-session.target" ];
      PartOf = [ "hyprland-session.target" ];
    };

    Service = {
      Type = "simple";
      ExecStart = "${eacProfileGuard}/bin/eac-profile-guard --dry-run";
      Environment = [
        "PATH=${lib.makeBinPath [ pkgs.bash pkgs.coreutils pkgs.gnugrep pkgs.libnotify ]}"
      ];
      Restart = "on-failure";
      RestartSec = 5;
    };

    Install.WantedBy = [ "hyprland-session.target" ];
  };
}
