# Advanced system configuration for rocinante-vm (convidado KVM/QEMU).
{
  ...
}:
{
  imports = [ ../_shared/vm-guest.nix ];

  config.boot.initrd = {
    availableKernelModules = [
      "virtio_pci"
      "virtio_scsi"
      "virtio_blk"
      "virtio_net"
      "virtio_balloon"
      "virtio_console"
      "virtio_gpu"
      "qxl"
      "bochs_drm"
      "ahci"
      "xhci_pci"
      "nvme"
      "usb_storage"
      "usbhid"
      "sd_mod"
      "sr_mod"
      "btrfs"
    ];
    kernelModules = [
      "btrfs"
      "virtio_balloon"
      "virtio_net"
      "virtio_pci"
    ];
  };
}
