{
  config,
  pkgs,
  lib,
  isWorkstation,
  isInstall,
  isVM ? false,
  ...
}:
let
  inherit (lib)
    mkIf
    mkDefault
    mkEnableOption
    optional
    optionals
    mkMerge
    ;
  cfg = config.hardware.cpu;
in
{
  options.hardware.cpu = {
    enable = lib.my.mkBool true "Enables cpu hardware defaults";
    hardenKernel = mkEnableOption "kernel hardening options";
    improveTCP = mkEnableOption "tcp extra config.";
    enableKvm = mkEnableOption "nested KVM virtualization for the configured CPU vendor.";
    cpuVendor = lib.my.mkEnum [
      "intel"
      "amd"
      "other"
    ] "other" "Vendor for the CPU, meant mostly for x86/x86_64 systems.";
  };

  config = mkIf cfg.enable {
    boot = {
      extraModprobeConfig = mkIf (cfg.enableKvm && cfg.cpuVendor != "other") ''
        options kvm_${cfg.cpuVendor} nested=1
      '';

      kernelModules = mkIf cfg.improveTCP [ "tcp_bbr" ];

      kernel = {
        sysctl = mkMerge [
          (mkIf cfg.hardenKernel {
            # Prevent unintentional fifo writes
            "fs.protected_fifos" = 2;

            # Prevent unintended writes to already-created files
            "fs.protected_regular" = 2;

            # Disable SUID binary dump
            "fs.suid_dumpable" = 0;

            # Require user to have CAP_SYSLOG to use dmesg
            "kernel.dmesg_restrict" = 1;

            # Prevent printing kernel pointers
            "kernel.kptr_restrict" = 2;

            # Disallow profiling at all levels without CAP_SYS_ADMIN
            "kernel.perf_event_paranoid" = 3;

            # Disable "Sysrq" key
            "kernel.sysrq" = 0;

            # Require CAP_BPF to use bpf
            "kernel.unprivileged_bpf_disabled" = 1;

            # Filter ARP packets to be responded on per-interface. Not sure why this isn't the default
            "net.ipv4.conf.all.arp_filter" = 1;

            # Filter Reverse Path
            "net.ipv4.conf.all.rp_filter" = mkDefault 1;

            # Log impossible addr packets
            "net.ipv4.conf.all.log_martians" = 1;
            "net.ipv4.conf.default.log_martians" = 1;
          })
          (mkIf cfg.improveTCP {
            ## TCP hardening
            # Prevent bogus ICMP errors from filling up logs.
            "net.ipv4.icmp_ignore_bogus_error_responses" = 1;

            # Reverse path filtering causes the kernel to do source validation of
            # packets received from all interfaces. This can mitigate IP spoofing.
            "net.ipv4.conf.default.rp_filter" = 1;
            "net.ipv4.conf.all.rp_filter" = mkDefault 1;

            # Protects against SYN flood attacks
            "net.ipv4.tcp_syncookies" = 1;

            # Incomplete protection again TIME-WAIT assassination
            "net.ipv4.tcp_rfc1337" = 1;

            # TCP optimization
            # TCP Fast Open is a TCP extension that reduces network latency by packing
            # data in the sender’s initial TCP SYN. Setting 3 = enable TCP Fast Open for
            # both incoming and outgoing connections:
            "net.ipv4.tcp_fastopen" = 3;

            # Bufferbloat mitigations + slight improvement in throughput & latency
            "net.ipv4.tcp_congestion_control" = "bbr";
            # "net.core.default_qdisc" = "cake";
          })
        ];
      };

      kernelParams = optional (cfg.cpuVendor == "intel") "intel_iommu=on";

    };

    environment.systemPackages = optionals isWorkstation (
      with pkgs;
      [
        usbutils
        pciutils
      ]
    );

    hardware = {
      cpu = {
        intel.updateMicrocode = cfg.cpuVendor == "intel";
        amd.updateMicrocode = mkIf (cfg.cpuVendor == "amd") config.hardware.enableRedistributableFirmware;
      };
      enableRedistributableFirmware = true;
    };

    services = {
      fwupd = {
        enable = mkIf (isInstall && isWorkstation && !isVM) (mkDefault true);
      };
      udev.extraRules = ''
        ACTION=="add|change", KERNEL=="[sv]d[a-z]", ATTR{queue/rotational}=="0", ATTR{queue/scheduler}="none"
      '';
    };
  };
}
