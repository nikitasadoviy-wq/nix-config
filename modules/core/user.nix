{
  pkgs,
  inputs,
  username,
  host,
  disableAseprite,
  fastInstall,
  ...
}:

{
  imports = [ inputs.home-manager.nixosModules.home-manager ];

  home-manager = {
    useUserPackages = true;
    useGlobalPkgs = true;
    extraSpecialArgs = { inherit inputs username host disableAseprite fastInstall; };
    users.${username} = {
      imports = [ ./../home ];
      home = { inherit username; homeDirectory = "/home/${username}"; stateVersion = "26.05"; };
      programs.home-manager.enable = true;
    };
    backupFileExtension = "hm-backup";
  };

  # Make Home Manager desktop entries discoverable by Rofi drun and other XDG launchers.
  # PAM propagates this into the graphical session; NixOS appends the system profile paths.
  environment.sessionVariables = {
    XDG_DATA_DIRS = [ "/etc/profiles/per-user/${username}/share" ];
    PATH = [ "/etc/profiles/per-user/${username}/bin" ];
  };

  users.users.${username} = {
    isNormalUser = true;
    description = username;
    extraGroups = [ "networkmanager" "wheel" ];
    shell = pkgs.zsh;
  };

  nix.settings.allowed-users = [ username ];
}