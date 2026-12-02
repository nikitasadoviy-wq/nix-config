{ config, nvidiaOpen ? false, ... }:
{
  # Lenovo IdeaPad Gaming 3 15ACH6: AMD Cezanne iGPU + NVIDIA RTX 2050.
  # Confirm these IDs with: lspci -D | grep -E 'VGA|3D|Display'
  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.nvidia = {
    modesetting.enable = true;
    powerManagement.enable = true;

    # Nix builds the NVIDIA kernel module against boot.kernelPackages.
    # Proprietary mode is the NixOS equivalent of a DKMS-style workflow.
    open = nvidiaOpen;
    package = config.boot.kernelPackages.nvidiaPackages.stable;

    nvidiaSettings = true;
    prime = {
      offload.enable = true;
      offload.enableOffloadCmd = true;
      amdgpuBusId = "PCI:6:0:0";
      nvidiaBusId = "PCI:1:0:0";
    };
  };
}
