# Declarative desktop settings bridge for NixOS hosts.
# Declares typed NixOS options and forwards non-null values to integrated Home Manager.
{ lib, ... }:
let
  dt = lib.my.desktopTypes;
in
{
  options.desktop = {
    theme = {
      name =
        lib.my.mkOptEx (lib.types.nullOr lib.types.str) null "Nome do tema desktop para o Home Manager."
          "catppuccin-mocha";
      accent = lib.my.mkOptEx (lib.types.nullOr (
        lib.types.enum dt.themeAccents
      )) null "Papel de cor de destaque para o Home Manager." "blue";
    };
    modifierKey = lib.my.mkOptEx (lib.types.nullOr (
      lib.types.enum dt.modifierKeys
    )) null "Tecla modificadora principal (Super ou Alt)." "Super";
    wallpaper = {
      directory =
        lib.my.mkOptEx (lib.types.nullOr lib.types.str) null
          "Caminho do diretório de papéis de parede para o Home Manager."
          "/home/juca/Pictures/Wallpapers";
    };
    monitors =
      lib.my.mkOptEx (lib.types.nullOr (lib.types.listOf dt.monitorType)) null
        "Lista de monitores para o Home Manager."
        [
          {
            name = "eDP-1";
            width = 1920;
            height = 1080;
            refresh = 60;
            primary = true;
          }
        ];
  };

  config = {
    home-manager.sharedModules = [
      (
        { osConfig, ... }:
        lib.mkIf (osConfig ? desktop) {
          desktop = {
            theme = {
              name = lib.mkIf (osConfig.desktop.theme.name != null) (
                lib.mkOverride 900 osConfig.desktop.theme.name
              );
              accent = lib.mkIf (osConfig.desktop.theme.accent != null) (
                lib.mkOverride 900 osConfig.desktop.theme.accent
              );
            };
            modifierKey = lib.mkIf (osConfig.desktop.modifierKey != null) (
              lib.mkOverride 900 osConfig.desktop.modifierKey
            );
            wallpaper.directory = lib.mkIf (osConfig.desktop.wallpaper.directory != null) (
              lib.mkOverride 900 osConfig.desktop.wallpaper.directory
            );
            monitors = lib.mkIf (osConfig.desktop.monitors != null) (
              lib.mkOverride 900 osConfig.desktop.monitors
            );
          };
        }
      )
    ];
  };
}
