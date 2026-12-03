{ config, pkgs, ... }:
{
  # Lenovo IdeaPad Gaming 3 15ACH6: AMD Cezanne iGPU + NVIDIA RTX 2050.
  # Keep AMD Mesa available for the integrated GPU and use the proprietary
  # NVIDIA kernel module for the dedicated GPU.
  boot.initrd.kernelModules = [ "amdgpu" ];
  hardware.graphics.extraPackages = with pkgs; [
    mesa
    vulkan-loader
  ];

  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.nvidia = {
    modesetting.enable = true;
    powerManagement.enable = true;

    # Build the proprietary NVIDIA module against the selected NixOS kernel.
    open = false;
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
