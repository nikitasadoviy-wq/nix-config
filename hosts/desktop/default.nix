{ ... }:
{
  imports = [
    ./hardware-configuration.nix
    ./../../modules/core
    ./../../modules/hardware/cpu/amd.nix
    ./../../modules/hardware/graphics/nvidia.nix
    ./../../modules/hardware/power/desktop.nix
  ];
}
