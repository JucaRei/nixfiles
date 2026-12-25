# Pacotes locais customizados (acessíveis via 'nix build .#<pacote>' e injetados pelo overlay localPackages)
pkgs:
let
  atticPush = pkgs.callPackage ./system/attic-push {
    attic-client = pkgs.unstable.attic-client;
  };
  nixCapped = pkgs.callPackage ./tools/nix-capped { };
in
{
  # Identidade visual e temas ativos
  juca-avatar = pkgs.callPackage ./desktop/avatar/juca-avatar { };
  sddm-theme-abstractdark =
    pkgs.callPackage ./system/display-managers/sddm/themes/sddm-theme-abstractdark
      { };

  # Aplicativos desktop e gerenciadores de janela
  antigravity-app = pkgs.callPackage ./desktop/tools/antigravity-app { };
  antigravity = pkgs.callPackage ./desktop/tools/antigravity-app { };
  bsp-layout = pkgs.callPackage ./desktop/bspwm/bsp-layout { };
  dwm-titus = pkgs.callPackage ./desktop/dwm-titus { };
  mdhero = pkgs.callPackage ./desktop/tools/mdhero { };

  # Cache binário Attic
  attic-push = atticPush;
  attic-push-tests = pkgs.callPackage ./system/attic-push/tests.nix { };
  attic-push-daemon-hook = pkgs.callPackage ./system/attic-push/hook-daemon.nix {
    attic-push = atticPush;
  };

  # Fontes locais ativas
  font-dubai = pkgs.callPackage ./fonts/dubai { };
  font-search = pkgs.callPackage ./fonts/font-search { };

  # Utilitários CLI do repositório
  cloneit = pkgs.callPackage ./tools/cloneit { };
  nx = pkgs.callPackage ./tools/nx { };
  nix-capped = nixCapped;
  nix-check-capped = pkgs.callPackage ./tools/nix-check-capped {
    nix-capped = nixCapped;
  };
  options-doc = pkgs.callPackage ./tools/options-doc { };
  whereis-nix = pkgs.callPackage ./tools/whereis-nix { };
}
