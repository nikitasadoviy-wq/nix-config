{ pkgs, ... }:
{
  # AMDGPU is in the Linux kernel; Mesa provides the userspace graphics stack.
  boot.initrd.kernelModules = [ "amdgpu" ];
  services.xserver.videoDrivers = [ "amdgpu" ];
  hardware.graphics.extraPackages = with pkgs; [
    mesa
    vulkan-loader
  ];
}
