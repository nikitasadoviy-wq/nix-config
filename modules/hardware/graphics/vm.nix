{ ... }:
{
  # QEMU/KVM virtual GPU: use the in-kernel virtio-gpu driver and the
  # generic DRM modesetting Xorg driver. Mesa provides userspace OpenGL/Vulkan.
  boot.initrd.kernelModules = [ "virtio_gpu" ];
  services.xserver.videoDrivers = [ "modesetting" ];

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };
}
