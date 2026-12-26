{
  config,
  lib,
  pkgs,
  username,
  ...
}:
let
  inherit (lib)
    mkIf
    concatStringsSep
    optionalString
    length
    ;
  inherit (lib.types)
    str
    ;
  cfg = config.nixos.services.virt-manager;
  user = "${username}";
in
{
  options = {
    nixos.services.virt-manager = {
      enable = lib.my.mkBool false "Enable virt-manager service.";
      vfioIds = lib.my.mkListOf str [ ] "The hardware IDs to pass through to a virtual machine.";
      platform = lib.my.mkEnum [
        "amd"
        "intel"
      ] "intel" "Which CPU platform the machine is using.";
      # Use `machinectl` and then `machinectl status <name>` to
      # get the unit "*.scope" of the virtual machine.
      machineUnits =
        lib.my.mkListOf str [ ]
          "The systemd *.scope units to wait for before starting Scream.";
    };
  };

  config = mkIf cfg.enable {
    boot = {
      kernelModules = [
        "kvm-${cfg.platform}"
        # "vfio_virqfd"
        "vfio_pci"
        "vfio_iommu_type1"
        "vfio"
      ];
      kernelParams = [
        "${cfg.platform}_iommu=on"
        "${cfg.platform}_iommu=pt"
        "kvm.ignore_msrs=1"
        # "vfio-pci.ids=${concatStringsSep "," cfg.vfioIds}"
      ];
      extraModprobeConfig =
        if (cfg.platform == "amd") then
          (optionalString (length cfg.vfioIds > 0) ''
            softdep amdgpu pre: vfio vfio-pci
            options vfio-pci ids=${concatStringsSep "," cfg.vfioIds}
          '')
        else if
          (
            config.hardware.graphics.cards.gpu == "nvidia"
            || config.hardware.graphics.cards.gpu == "hybrid-nvidia"
          )
        then
          (optionalString (length cfg.vfioIds > 0) ''
            softdep nvidia pre: vfio vfio-pci
            options vfio-pci ids=${concatStringsSep "," cfg.vfioIds}
          '')
        else if cfg.platform == "intel" then
          (optionalString (length cfg.vfioIds > 0) ''
            softdep drm pre: vfio vfio-pci
            options vfio-pci ids=${concatStringsSep "," cfg.vfioIds}
          '')
        else
          "";
    };

    programs = {
      virt-manager = {
        enable = true;
        package = pkgs.virt-manager;
      };
      dconf = {
        enable = true;
        profiles = {
          user = {
            databases = [
              {
                settings = {
                  "org/virt-manager/virt-manager" = {
                    xmleditor-enabled = true;
                  };
                  "org/virt-manager/virt-manager/connections" = {
                    autoconnect = [ "qemu:///session" ];
                    uris = [
                      "qemu:///system"
                      "qemu:///session"
                    ];
                  };
                };
              }
            ];
          };
        };
      };
    };

    environment = {
      systemPackages = with pkgs; [
        # looking-glass-client
        spice-gtk # fix usb redirect
        virtiofsd
      ];

      etc = {
        "looking-glass-client.ini" = {
          user = "+${toString config.users.users.${user}.uid}";
          source = ./client.ini;
        };
      };
    };

    services = {
      spice-vdagentd = {
        enable = true;
      };
    };

    systemd = {
      tmpfiles.rules = [
        "f /dev/shm/looking-glass 0660 ${user} qemu-libvirtd -"
        "f /dev/shm/scream 0660 ${user} qemu-libvirtd -"
        "d /run/virt-manager 0755 ${user} ${user} -"
      ];
    };

    virtualisation = {
      libvirtd = {
        enable = true;
        extraConfig = ''
          user="${user}"
        '';
        onBoot = "ignore";
        onShutdown = "shutdown";
        qemu = {
          package = pkgs.qemu_kvm;
          runAsRoot = false; # true;
          swtpm = {
            enable = true;
            package = pkgs.swtpm;
          };
          verbatimConfig = ''
            namespaces = []
            # user = "+${builtins.toString config.users.users.${username}.uid}"

            # Whether libvirt should dynamically change file ownership
            # to match the configured user/group above. Defaults to 1.
            # Set to 0 to disable file ownership changes
            dynamic_ownership = 0
          '';
        };
      };
      spiceUSBRedirection = {
        enable = true;
      };
    };

    users = {
      users.${username} = {
        extraGroups = [
          "qemu-libvirtd"
          "libvirtd"
          "disk"
        ];
      };
    };
  };
}
