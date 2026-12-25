# What it is: Simple package installer for CLI and GUI applications by name.
# How to enable: Set `my.apps.cli = [ "..." ];` or `my.apps.gui = [ "..." ];` in apps.nix.
# Example: my.apps.cli = [ "htop" "ripgrep" ]; my.apps.gui = [ "firefox" ];
{
  config,
  lib,
  pkgs,
  nixGLWrapper ? lib.id,
  ...
}:

{
  options.my.apps = lib.my.apps.mkOptions;

  config = {
    home.packages = lib.my.apps.resolvePackages {
      inherit pkgs;
      cfg = config.my.apps;
      guiWrapper = nixGLWrapper;
    };
  };
}
