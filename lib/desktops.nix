# lib/desktops.nix — Tabela declarativa única de ambientes gráficos suportados.
let
  supported = {
    bspwm = {
      displayServer = "x11";
      hasHomeModule = true;
      hasNixosModule = true;
    };
    dwm = {
      displayServer = "x11";
      hasHomeModule = true;
      hasNixosModule = true;
    };
    mangowm = {
      displayServer = "wayland";
      hasHomeModule = true;
      hasNixosModule = true;
    };
    hyprland = {
      displayServer = "wayland";
      hasHomeModule = true;
      hasNixosModule = true;
    };
    xfce4 = {
      displayServer = "x11";
      hasHomeModule = true;
      hasNixosModule = true;
    };
    pantheon = {
      displayServer = "wayland";
      hasHomeModule = false;
      hasNixosModule = true;
    };
    sway = {
      displayServer = "wayland";
      hasHomeModule = false;
      hasNixosModule = false;
    };
    i3 = {
      displayServer = "x11";
      hasHomeModule = false;
      hasNixosModule = false;
    };
  };

  validNames = builtins.attrNames supported ++ [ "mango" ];
in
{
  inherit supported validNames;

  isValid = name: name == null || builtins.elem name validNames;
}
