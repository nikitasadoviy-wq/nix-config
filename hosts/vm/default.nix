{ lib, username, vmSshPublicKey ? "", ... }:
let
  sshEnabled = vmSshPublicKey != "";
in
{
  imports = [
    ./hardware-configuration.nix
    ./../../modules/core
    ./../../modules/hardware/graphics/vm.nix
  ];

  boot.loader.efi.canTouchEfiVariables = true;

  services.openssh = {
    enable = sshEnabled;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PubkeyAuthentication = true;
      PermitRootLogin = "no";
    };
  };

  users.users.${username}.openssh.authorizedKeys.keys = lib.optional sshEnabled vmSshPublicKey;

  networking.networkmanager.enable = true;
  hardware.bluetooth.enable = lib.mkForce false;
}
