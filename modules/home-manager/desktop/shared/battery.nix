# What it is: Low-battery, critical-battery, and charger notifications via batsignal (X11 & Wayland).
# How to enable: Enabled automatically on workstations (`desktop.shared.battery.enable = true`).
# Example: desktop.shared.battery = { enable = true; warning = 20; critical = 10; danger = 5; };
{
  config,
  lib,
  isWorkstation ? true,
  ...
}:
let
  inherit (lib) mkIf optionals;
  cfg = config.desktop.shared.battery;
in
{
  options.desktop.shared.battery = {
    enable = lib.my.mkBool isWorkstation "Habilitar alertas declarativos de bateria baixa, crítica e carregador via batsignal.";

    warning = lib.my.mkInt 20 "Porcentagem de bateria para disparar notificação de aviso.";

    critical = lib.my.mkInt 10 "Porcentagem de bateria para disparar notificação crítica persistente.";

    danger = lib.my.mkInt 5 "Porcentagem de bateria em nível de perigo.";

    full = lib.my.mkInt 98 "Porcentagem de bateria para avisar carga completa (0 para desativar).";

    notifyPlugged = lib.my.mkBool true "Notificar quando o carregador for conectado ou desconectado.";

    dangerCommand =
      lib.my.mkOpt (lib.types.nullOr lib.types.str) null
        "Comando opcional executado ao atingir o nível de perigo (ex.: \"systemctl suspend\").";
  };

  config = mkIf cfg.enable {
    services.batsignal = {
      enable = true;
      extraArgs = [
        "-w"
        (toString cfg.warning)
        "-c"
        (toString cfg.critical)
        "-d"
        (toString cfg.danger)
        "-W"
        "Bateria baixa: conecte o carregador."
        "-C"
        "Bateria crítica! Conecte o carregador imediatamente."
      ]
      ++ optionals (cfg.full > 0) [
        "-f"
        (toString cfg.full)
        "-F"
        "Bateria carregada."
      ]
      ++ optionals cfg.notifyPlugged [ "-p" ]
      ++ optionals (cfg.dangerCommand != null) [
        "-D"
        cfg.dangerCommand
      ];
    };
  };
}
