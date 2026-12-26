# What it is: DWM tiling window manager (Titus edition with quickshell status).
# How to enable: Set `desktop = "dwm";` in hosts.nix or `desktop.dwm.enable = true;`.
# Example: desktop.dwm.enable = true;
{
  config,
  lib,
  pkgs,
  ...
}:
{
  imports = lib.my.importDir ./.;

  config = lib.mkIf config.desktop.dwm.enable {
    desktop.display-servers.backend = "x11";
    desktop.theme.xsettingsd.enable = lib.mkDefault true;

    # Programas Padrão integrados
    system.programs = {
      terminal = {
        enable = lib.mkDefault true;
        name = lib.mkDefault "alacritty";
      };
      file-manager.default = lib.mkDefault "thunar";
      tools.flameshot.enable = true;
      documents.zathura.enable = true;
    };

    # Desativar geração de symlinks read-only do settings.ini pelo Home Manager
    # para permitir que o motor de temas do dwm-titus (theme-apply.sh e QML) edite os arquivos.
    # Standard priority (100) safely overrides theme module's mkDefault true (priority 1000).
    gtk.enable = false;

    home.packages = [
      config.desktop.theme.gtk.package
      config.desktop.theme.icons.package
      config.desktop.theme.cursor.package
      pkgs.cantarell-fonts
    ];

    xdg.mimeApps.defaultApplications = {
      "image/png" = [ "sxiv.desktop" ];
      "image/jpeg" = [ "sxiv.desktop" ];
      "image/jpg" = [ "sxiv.desktop" ];
      "image/gif" = [ "sxiv.desktop" ];
      "image/webp" = [ "sxiv.desktop" ];
      "image/bmp" = [ "sxiv.desktop" ];
    };
  };
}
