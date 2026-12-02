{ pkgs, ... }:
{
  boot = {
    loader = {
      limine = {
        enable = true;
        maxGenerations = 10;
      };

      efi.canTouchEfiVariables = true;
    };

    kernelPackages = pkgs.linuxPackages_zen;

    # Xbox/XInput, PlayStation and legacy joystick/uinput compatibility.
    kernelModules = [
      "xpad"
      "hid_playstation"
      "hid_sony"
      "joydev"
      "uinput"
    ];

    supportedFilesystems = [ "ntfs" ];
  };
}
