{
  lib,
  ...
}:
let
  inherit (lib) mkOverride;
in
{
  config = {
    # Prioridade 950: sobrepõe o mkDefault (1000) do perfil workstation, mas cede
    # para qualquer valor explícito (100) definido em settings.nix ou home.nix.
    desktop = {
      touchpad.enable = mkOverride 950 false;
      bspwm.picom.enable = mkOverride 950 false;
    };

    system.programs.multimedia.mpv = {
      hybridGraphics = mkOverride 950 false;
    };
  };
}
