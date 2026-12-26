# Advanced system configuration for rocinante-hyperv (convidado Hyper-V).
{
  ...
}:
{
  imports = [ ../_shared/vm-guest.nix ];

  config = {
    # Integração nativa com o Windows Hyper-V.
    virtualisation.hypervGuest.enable = true;

    boot.initrd = {
        availableKernelModules = [
          "hv_vmbus"
          "hv_storvsc"
          "hv_netvsc"
          "hv_balloon"
          "hv_utils"
          "hyperv_keyboard"
          "hyperv_fb"
          "hid_hyperv"
          "ahci"
          "ata_piix"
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
          "hv_vmbus"
          "hv_storvsc"
          "hv_netvsc"
          "hv_balloon"
          "hv_utils"
        ];
    };
  };
}
