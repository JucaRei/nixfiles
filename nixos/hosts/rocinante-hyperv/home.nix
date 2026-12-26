{
  pkgs,
  ...
}:
{
  config = {
    system.programs = {
      editors.antigravity.enable = true;
      multimedia.mpv.profile = "software";
    };

    # Ativa compositor picom no Hyper-V usando xrender (evita falha de falta de GL visual em VM)
    desktop.bspwm.picom = {
      enable = true;
      backend = "xrender";
      animations.enable = false;
    };

    programs.antigravity-cli.enable = true;

    home.packages = [
      pkgs.direnv
      pkgs.btop
      pkgs.xrandr
    ];
  };
}
