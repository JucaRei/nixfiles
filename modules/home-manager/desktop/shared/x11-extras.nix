# What it is: X11 desktop completeness extras (greenclip clipboard history, unclutter, numlockx, caffeine).
# How to enable: Enabled automatically on X11 workstations (`desktop.shared.x11Extras.enable = true`).
# Example: desktop.shared.x11Extras = { enable = true; unclutter.timeout = 5; };
{
  config,
  lib,
  pkgs,
  isWorkstation ? true,
  ...
}:
let
  inherit (lib) mkIf optionals;
  cfg = config.desktop.shared.x11Extras;
  isX11 = (config.desktop.display-servers.backend or null) == "x11";
  lockTimeout = toString (config.desktop.bspwm.lock.timeout or 600);
  dpmsTimeout = toString (config.desktop.bspwm.lock.dpmsTimeout or 900);

  caffeineToggle = pkgs.writeShellApplication {
    name = "caffeine-toggle";
    runtimeInputs = [
      pkgs.xset
      pkgs.libnotify
      pkgs.coreutils
    ];
    text = ''
      STATE_FILE="''${XDG_RUNTIME_DIR:-/tmp}/desktop-caffeine.state"
      if [ -f "$STATE_FILE" ]; then
        rm -f "$STATE_FILE"
        xset s ${lockTimeout} ${lockTimeout} +dpms dpms ${lockTimeout} ${dpmsTimeout} $(( ${dpmsTimeout} + 300 )) 2>/dev/null || true
        notify-send -a "Cafeína" -u low -i "caffeine-cup-empty" -t 2000 "Modo Cafeína: Desativado" "Bloqueio automático e economia de tela restaurados."
      else
        touch "$STATE_FILE"
        xset s off -dpms 2>/dev/null || true
        notify-send -a "Cafeína" -u low -i "caffeine-cup-full" -t 2000 "Modo Cafeína: Ativado" "Tela não será bloqueada nem desligada automaticamente."
      fi
    '';
  };
in
{
  options.desktop.shared.x11Extras = {
    enable =
      lib.my.mkBool (isWorkstation && isX11)
        "Habilitar complementos X11 (histórico de clipboard greenclip, unclutter, numlockx e modo cafeína).";

    clipboard.enable = lib.my.mkBool true "Habilitar daemon de histórico de área de transferência (greenclip).";

    unclutter = {
      enable = lib.my.mkBool true "Ocultar automaticamente o cursor do mouse quando inativo no X11.";
      timeout = lib.my.mkInt 5 "Segundos de inatividade antes de ocultar o cursor.";
    };

    numlock.enable = lib.my.mkBool true "Disponibilizar numlockx para ativar NumLock no início da sessão X11.";

    caffeine.enable = lib.my.mkBool true "Instalar script caffeine-toggle para inibir bloqueio/DPMS no X11.";
  };

  config = mkIf (cfg.enable && isX11) {
    home.packages =
      optionals cfg.clipboard.enable [ pkgs.haskellPackages.greenclip ]
      ++ optionals cfg.numlock.enable [ pkgs.numlockx ]
      ++ optionals cfg.caffeine.enable [ caffeineToggle ];

    services.unclutter = mkIf cfg.unclutter.enable {
      enable = true;
      package = pkgs.unclutter-xfixes;
      inherit (cfg.unclutter) timeout;
    };

    systemd.user.services.greenclip = mkIf cfg.clipboard.enable {
      Unit = {
        Description = "Greenclip X11 clipboard history daemon";
        PartOf = [ "graphical-session.target" ];
        After = [ "graphical-session.target" ];
      };
      Service = {
        ExecStart = "${pkgs.haskellPackages.greenclip}/bin/greenclip daemon";
        Restart = "on-failure";
        RestartSec = 2;
      };
      Install = {
        WantedBy = [ "graphical-session.target" ];
      };
    };
  };
}
