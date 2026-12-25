{
  config,
  lib,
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

    programs = {
      antigravity-cli.enable = true;

      # Adiciona a extensão Continue (Chat + Autocomplete com Gemini) no VS Code do Hyper-V
      vscode.profiles.default.extensions = lib.mkIf config.system.programs.editors.vscode.enable (
        pkgs.nix4vscode.forVscode [
          "Continue.continue"
        ]
      );
    };

    home.packages = [
      pkgs.direnv
      pkgs.btop
      pkgs.xrandr
    ];
  };
}
