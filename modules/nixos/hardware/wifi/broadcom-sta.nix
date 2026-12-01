# What it is: Driver proprietário Broadcom STA (módulo `wl`) para chips BCM43xx.
# How to enable: `hardware.wifi.broadcomSta.enable = true;` no host que usa esse hardware.
# Why it exists: o driver é marcado como inseguro (CVE-2019-9501/9502) e só deve ser
# permitido no host que realmente precisa dele — nunca globalmente.
{
  config,
  lib,
  ...
}:
let
  cfg = config.hardware.wifi.broadcomSta;
in
{
  options.hardware.wifi.broadcomSta = {
    enable = lib.my.mkBool false "Habilita o driver Broadcom STA (wl) para chips BCM43xx e permite o pacote inseguro apenas neste host.";
  };

  config = lib.mkIf cfg.enable {
    nixpkgs.config.allowInsecurePredicate = pkg: lib.hasInfix "broadcom-sta" (lib.getName pkg);

    boot = {
      # Drivers open-source que conflitam com o broadcom-sta.
      blacklistedKernelModules = [
        "b43"
        "b43legacy"
        "bcma"
        "brcmsmac"
        "brcmfmac"
        "ssb"
      ];

      extraModulePackages = [
        config.boot.kernelPackages.broadcom_sta
      ];
    };
  };
}
