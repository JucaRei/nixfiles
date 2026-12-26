# What it is: Night light (blue light filter) for traditional Wayland compositors via wlsunset.
# How to enable: Enabled automatically on traditional Wayland shell (`desktop.wayland.traditional.wlsunset.enable = true`).
# Example: desktop.wayland.traditional.wlsunset = { enable = true; temperature.night = 4000; };
{
  config,
  lib,
  ...
}:
let
  inherit (lib) mkIf;
  isWayland = (config.desktop.display-servers.backend or null) == "wayland";
  isTraditional = isWayland && (config.desktop.wayland.shell or "traditional") == "traditional";
  cfg = config.desktop.wayland.traditional.wlsunset;
in
{
  options.desktop.wayland.traditional.wlsunset = {
    enable = lib.my.mkBool isTraditional "Habilitar filtro de luz noturna (wlsunset) no shell tradicional Wayland.";

    latitude = lib.my.mkStr "-23.5" "Latitude para cálculo automático do pôr do sol.";

    longitude = lib.my.mkStr "-46.6" "Longitude para cálculo automático do pôr do sol.";

    temperature = {
      day = lib.my.mkInt 6500 "Temperatura de cor diurna em Kelvin.";
      night = lib.my.mkInt 4200 "Temperatura de cor noturna em Kelvin.";
    };
  };

  config = mkIf (isTraditional && cfg.enable) {
    services.wlsunset = {
      enable = true;
      inherit (cfg) latitude longitude temperature;
    };
  };
}
