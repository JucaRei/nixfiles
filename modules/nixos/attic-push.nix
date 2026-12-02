{
  pkgs,
  ...
}:

let
  atticPush = pkgs.attic-push;
in
{
  # Captura todas as saídas construídas localmente pelo daemon.
  nix.settings.post-build-hook = "${atticPush}/bin/attic-push-hook";

  # Estado exclusivo do serviço root.
  systemd.tmpfiles.rules = [
    "d /var/lib/attic-push 0700 root root -"
    "d /var/lib/attic-push/queue 0700 root root -"
    "d /var/lib/attic-push/roots 0700 root root -"
    "d /var/lib/attic-push/processing 0700 root root -"
    "d /var/lib/attic-push/.config 0700 root root -"
  ];

  systemd.services.attic-push = {
    description = "Publish local Nix outputs to Attic";

    unitConfig = {
      StartLimitIntervalSec = 0;
    };

    serviceConfig = {
      Type = "oneshot";
      User = "root";
      Group = "root";
      UMask = "0077";
      TimeoutStartSec = "infinity";

      Restart = "on-failure";
      RestartSec = "60s";

      ExecStart = "${atticPush}/bin/attic-push-worker";

      Environment = [
        "HOME=/var/lib/attic-push"
        "XDG_CONFIG_HOME=/var/lib/attic-push/.config"
        "ATTIC_PUSH_STATE_DIR=/var/lib/attic-push"
        "ATTIC_PUSH_CACHE=transpeed:homelab"
      ];
    };
  };

  systemd.paths.attic-push = {
    description = "Watch Attic push queue";
    wantedBy = [ "multi-user.target" ];

    pathConfig = {
      PathExistsGlob = "/var/lib/attic-push/queue/*";
      Unit = "attic-push.service";
    };
  };

  systemd.timers.attic-push = {
    description = "Retry pending Attic uploads";
    wantedBy = [ "timers.target" ];

    timerConfig = {
      OnBootSec = "2m";
      OnUnitActiveSec = "5m";
      Unit = "attic-push.service";
    };
  };
}
