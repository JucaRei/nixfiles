# What it is: Hyprland dynamic tiling Wayland compositor with fluid animations.
# How to enable: Set `desktop = "hyprland";` in hosts.nix or `desktop.hyprland.enable = true;`.
# Example: desktop.hyprland.enable = true;
{
  config,
  lib,
  ...
}:
{
  imports = lib.my.importDir ./.;

  config = lib.mkIf config.desktop.hyprland.enable {
    desktop.display-servers.backend = "wayland";

    home.sessionVariables = {
      HYPRCURSOR_THEME = config.desktop.theme.cursor.name;
      HYPRCURSOR_SIZE = toString config.desktop.theme.cursor.size;
    };
  };
}
