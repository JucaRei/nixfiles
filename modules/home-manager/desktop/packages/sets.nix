# Conjuntos reutilizáveis de pacotes para ambientes desktop (X11 e Wayland).
# Consumido por BSPWM, DWM, Hyprland e MangoWM.
{
  pkgs,
}:
let
  x11-core = [
    pkgs.xdotool
    pkgs.wmctrl
    pkgs.xprop
    pkgs.xset
    pkgs.xsetroot
    pkgs.xrandr
    pkgs.xrdb
    pkgs.xinput
    pkgs.xss-lock
    pkgs.glib
    pkgs.dconf
    pkgs.xkbset
    pkgs.feh
    pkgs.bc
    pkgs.jq
    pkgs.networkmanagerapplet
    pkgs.pavucontrol
    pkgs.pamixer
    pkgs.playerctl
    pkgs.brightnessctl
    pkgs.galculator
    pkgs.libnotify
  ];

  wayland-core = [
    pkgs.pavucontrol
    pkgs.pamixer
    pkgs.playerctl
    pkgs.brightnessctl
    pkgs.libnotify
    pkgs.networkmanagerapplet
    pkgs.galculator
    pkgs.xdg-utils
  ];

  clipboard = {
    x11 = [
      pkgs.xclip
      pkgs.xsel
    ];
    wayland = [
      pkgs.wl-clipboard
      pkgs.cliphist
    ];
  };

  screenshot = {
    x11 = [
      pkgs.maim
      pkgs.slop
      pkgs.xcolor
    ];
    wayland = [
      pkgs.grim
      pkgs.slurp
      pkgs.swappy
    ];
  };

  notifications = [
    pkgs.libnotify
  ];

  fonts = [
    pkgs.inter
    pkgs.cantarell-fonts
    pkgs.noto-fonts-cjk-sans
    pkgs.ipafont
  ];
in
{
  inherit
    x11-core
    wayland-core
    clipboard
    screenshot
    notifications
    fonts
    ;

  # Pacotes de compatibilidade X11 para distribuições não-NixOS (Debian/Fedora/standalone)
  x11-standalone = [
    pkgs.glibcLocales
    pkgs.at-spi2-atk
    pkgs.xinit
    pkgs.libxcomposite
    pkgs.libxinerama
    pkgs.libxcb
    pkgs.xdpyinfo
    pkgs.xkill
    pkgs.xwininfo
    pkgs.xdg-utils
    pkgs.xdg-user-dirs
    pkgs.xdg-desktop-portal-gtk
    pkgs.dialog
  ];

  # Pacotes de compatibilidade Wayland para distribuições não-NixOS
  wayland-standalone = [
    pkgs.glibcLocales
    pkgs.xdg-desktop-portal-gtk
  ];

  # Launchers e Menus de Aplicações
  launcher = {
    x11 = [
      pkgs.rofi
      pkgs.rofi-power-menu
      pkgs.dmenu
    ];
    wayland = [
      pkgs.rofi-wayland
    ];
  };

  # Conjuntos consolidados padrão (sets completos por servidor gráfico)
  x11 = x11-core ++ clipboard.x11 ++ screenshot.x11 ++ notifications ++ fonts;
  wayland = wayland-core ++ clipboard.wayland ++ screenshot.wayland ++ notifications ++ fonts;
}
