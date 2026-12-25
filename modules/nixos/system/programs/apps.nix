# What it is: Simple package installer for CLI and GUI applications on NixOS.
# How to enable: Set `my.apps.cli = [ "..." ];` or `my.apps.gui = [ "..." ];` in apps.nix.
# Example: my.apps.cli = [ "htop" "ripgrep" ]; my.apps.gui = [ "firefox" ];
{
  config,
  lib,
  pkgs,
  ...
}:

{
  options.my.apps = lib.my.apps.mkOptions;

  config = {
    environment.systemPackages = lib.my.apps.resolvePackages {
      inherit pkgs;
      cfg = config.my.apps;
    };
  };
}
