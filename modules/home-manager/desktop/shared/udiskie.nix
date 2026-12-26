# What it is: Automatic mounting and notifications for removable USB/SD media via udiskie.
# How to enable: Enabled automatically on workstations (`desktop.shared.udiskie.enable = true`).
# Example: desktop.shared.udiskie = { enable = true; tray = "auto"; };
{
  config,
  lib,
  isWorkstation ? true,
  ...
}:
let
  inherit (lib) mkIf;
  cfg = config.desktop.shared.udiskie;
in
{
  options.desktop.shared.udiskie = {
    enable = lib.my.mkBool isWorkstation "Habilitar automontagem e notificações de mídias removíveis (USB/SD) via udiskie.";

    automount = lib.my.mkBool true "Montar automaticamente novos dispositivos removíveis.";

    notify = lib.my.mkBool true "Exibir notificações ao montar ou desmontar dispositivos.";

    tray = lib.my.mkEnum [
      "always"
      "auto"
      "never"
    ] "auto" "Exibição do ícone do udiskie na bandeja do sistema.";
  };

  config = mkIf cfg.enable {
    services.udiskie = {
      enable = true;
      inherit (cfg) automount notify tray;
    };
  };
}
