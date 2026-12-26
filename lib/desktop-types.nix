# lib/desktop-types.nix — Tipos compartilhados entre Home Manager e a ponte NixOS.
{ lib }:

let
  modifierKeys = [
    "Super"
    "Alt"
    "Ctrl"
    "super"
    "alt"
    "ctrl"
    "SUPER"
    "ALT"
    "CTRL"
    "Mod4"
    "Mod1"
    "mod4"
    "mod1"
  ];

  themeAccents = [
    "red"
    "orange"
    "yellow"
    "green"
    "teal"
    "cyan"
    "blue"
    "purple"
    "pink"
  ];

  monitorType = lib.types.submodule {
    options = {
      name = lib.my.mkStr "" "Identificador da saída/monitor (ex: eDP-1, HDMI-A-1, DP-1, Virtual-1)";

      width = lib.my.mkInt 1920 "Largura em pixels da resolução nativa ou desejada";

      height = lib.my.mkInt 1080 "Altura em pixels da resolução nativa ou desejada";

      refresh =
        lib.my.mkOpt (lib.types.either lib.types.int lib.types.float) 60
          "Taxa de atualização em Hz";

      x = lib.my.mkInt 0 "Posição X horizontal no canvas de monitores";

      y = lib.my.mkInt 0 "Posição Y vertical no canvas de monitores";

      scale =
        lib.my.mkOpt (lib.types.either lib.types.int lib.types.float) 1.0
          "Fator de escala de renderização (DPI scale)";

      primary = lib.my.mkBool false "Define se o monitor é primário (relevante no X11/xrandr)";

      enabled = lib.my.mkBool true "Se o monitor está ativo e habilitado";

      transform = lib.my.mkEnum [
        "normal"
        "90"
        "180"
        "270"
        "flipped"
        "flipped-90"
        "flipped-180"
        "flipped-270"
      ] "normal" "Rotação e orientação da tela";
    };
  };
in
{
  inherit modifierKeys themeAccents monitorType;
}
