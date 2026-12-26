# What it is: BSPWM tiling window manager environment with sxhkd and polybar.
# How to enable: Set `desktop = "bspwm";` in hosts.nix or `desktop.bspwm.enable = true;`.
# Example: desktop.bspwm.enable = true;
{
  config,
  lib,
  ...
}:
{
  imports = lib.my.importDir ./.;

  config = lib.mkIf config.desktop.bspwm.enable {
    desktop.display-servers.backend = "x11";
    desktop.theme.xsettingsd.enable = lib.mkDefault true;

    dconf.settings = {
      "org/blueman/general" = {
        # Usar o daemon de notificações (Dunst) para alertas normais com auto-dismiss
        notification-daemon = true;
        plugin-list = [ "!StatusIcon" ];
      };
    };
  };
}
