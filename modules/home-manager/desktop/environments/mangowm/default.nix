# What it is: MangoWM Wayland compositor (dwl-based lightweight tiling window manager).
# How to enable: Set `desktop = "mangowm";` in hosts.nix or `desktop.mangowm.enable = true;`.
# Example: desktop.mangowm.enable = true;
{
  config,
  lib,
  ...
}:
{
  imports = lib.my.importDir ./.;

  config = lib.mkIf config.desktop.mangowm.enable {
    desktop.display-servers.backend = "wayland";
  };
}
