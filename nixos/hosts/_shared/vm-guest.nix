# Configuração compartilhada dos convidados de VM do rocinante.
# Usado por rocinante-vm (KVM/QEMU) e rocinante-hyperv (Hyper-V).
# Cada host adiciona apenas os módulos de initrd e a integração específica.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  isX11 = (config.desktop.display-servers.backend == "x11") || config.services.xserver.enable;
in
{
  imports = [
    (lib.my.disk.btrfs {
      device = lib.mkDefault "/dev/sda";
      tableType = "gpt";
      swapSize = "4G";
    })
  ];

  config = {
    hardware.cpu = {
      enable = true;
      cpuVendor = "intel";
      enableKvm = true;
      improveTCP = true;
    };

    system.boot = {
      enable = true;
      bootType = "efi";
      bootManager = "grub";
      device = "/dev/sda";
      plymouth = true;
      silentBoot = true;
    };

    boot = {
      kernelPackages = pkgs.unstable.linuxPackages_zen;

      initrd = {
        systemd.enable = false;
        supportedFilesystems = [
          "btrfs"
          "vfat"
        ];
      };

      kernelParams = [
        "mitigations=off"
        "nowatchdog"
        "transparent_hugepage=madvise"
        "elevator=none"
        "video=hyperv_fb:1920x1080"
      ];

      kernel.sysctl = {
        "vm.swappiness" = 150;
        "vm.vfs_cache_pressure" = 50;
        "vm.page-cluster" = 0;
      };
    };

    zramSwap = {
      enable = true;
      algorithm = "lz4";
      memoryPercent = 50;
      priority = 100;
    };

    services = {
      xserver = lib.mkIf isX11 {
        xkb = {
          layout = "us";
          variant = "intl";
          options = "terminate:ctrl_alt_bksp";
        };
      };

      openssh = {
        enable = true;
        settings = {
          PasswordAuthentication = true;
          KbdInteractiveAuthentication = true;
          PermitRootLogin = "yes";
        };
        startWhenNeeded = false;
      };
    };

    networking = {
      search = [ "home.lan" ];
      nameservers = [
        "10.10.10.25"
        "1.1.1.1"
        "8.8.8.8"
      ];
      networkmanager.enable = true;
    };
  };
}
