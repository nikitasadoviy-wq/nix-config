{ ... }:
{
  # VMware Workstation/Player guest graphics (SVGA3D).
  # Enable 3D acceleration in the VM settings for accelerated graphics.
  virtualisation.vmware.guest.enable = true;

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };
}
