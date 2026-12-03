{ config, lib, pkgs, host, ... }:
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

  # Limine's NixOS integration renders specialisations as selectable
  # sub-entries beneath each generation. Keep the Zen kernel as the default
  # and provide a standard-kernel profile for gaming on physical hosts.
  specialisation = lib.optionalAttrs (host != "vm") {
    gaming.configuration = {
      boot.kernelPackages = lib.mkForce pkgs.linuxPackages;

      # EAC Linux v2 platform prerequisites. Do not use iommu=pt:
      # Epic requires IOMMU enabled with passthrough disabled.
      boot.kernelParams = [
        "lockdown=integrity"
        "iommu=on"
        "amd_iommu=on"
      ];

      # Prevent kexec-based replacement of the measured booted kernel.
      boot.kexec.enable = lib.mkForce false;
      security.protectKernelImage = true;

      assertions = [
        {
          assertion = builtins.elem "bpf" config.security.lsm;
          message = "The gaming profile requires the BPF LSM to be enabled.";
        }
      ];
    };
  };
}
