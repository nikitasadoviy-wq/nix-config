{ ... }:
{
  # Lenovo IdeaPad Gaming 3 15ACH6: AMD Cezanne iGPU + NVIDIA RTX 2050.
  # Confirm these IDs with: lspci -D | grep -E 'VGA|3D|Display'
  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.nvidia = {
    modesetting.enable = true;
    powerManagement.enable = true;
    open = true;
    nvidiaSettings = true;
    prime = {
      offload.enable = true;
      offload.enableOffloadCmd = true;
      amdgpuBusId = "PCI:6:0:0";
      nvidiaBusId = "PCI:1:0:0";
    };
  };
}
