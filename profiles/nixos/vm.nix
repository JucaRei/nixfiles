{
  config,
  lib,
  ...
}:
let
  inherit (lib) mkDefault mkIf;
in
{
  config = mkIf (!config.virtualisation.hypervGuest.enable) {
    services.qemuGuest.enable = mkDefault true;
    services.spice-vdagentd.enable = mkDefault true;
  };
}
