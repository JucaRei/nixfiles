{
  lib,
  pkgs,
  osConfig ? null,
  ...
}:

let
  isNixOS = osConfig != null;
  atticPush = pkgs.attic-push;
  stateDir = "%h/.local/state/attic-push";
in
{
  config = lib.mkIf (!isNixOS) {
    home.packages = [
      pkgs.unstable.attic-client
      atticPush
    ];

    # Enfileira a nova geração após a criação dos arquivos da geração.
    # Não faz upload durante a ativação do Home Manager.
    home.activation.attic-push-enqueue = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      if [[ -n ''${newGenPath:-} ]]; then
        $DRY_RUN_CMD env \
          ATTIC_PUSH_STATE_DIR="$HOME/.local/state/attic-push" \
          ${atticPush}/bin/attic-push-enqueue "$newGenPath" || true
      fi
    '';

    systemd.user.paths.attic-push = {
      Unit = {
        Description = "Watch Attic push queue";
      };

      Path = {
        PathExistsGlob = "%h/.local/state/attic-push/queue/*";
        Unit = "attic-push.service";
      };

      Install = {
        WantedBy = [ "default.target" ];
      };
    };

    systemd.user.services.attic-push = {
      Unit = {
        Description = "Publish Home Manager generations to Attic";
      };

      Service = {
        Type = "oneshot";
        ExecStart = "${atticPush}/bin/attic-push-worker";

        UMask = "0077";
        TimeoutStartSec = "infinity";

        Environment = [
          "HOME=%h"
          "XDG_CONFIG_HOME=%h/.config"
          "ATTIC_PUSH_STATE_DIR=${stateDir}"
          "ATTIC_PUSH_CACHE=transpeed:homelab"
        ];
      };
    };

    systemd.user.timers.attic-push = {
      Unit = {
        Description = "Retry pending Attic uploads";
      };

      Timer = {
        OnBootSec = "2m";
        OnUnitActiveSec = "5m";
        Unit = "attic-push.service";
      };

      Install = {
        WantedBy = [ "timers.target" ];
      };
    };
  };
}
