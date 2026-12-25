{
  config,
  lib,
  pkgs,
  isISO ? false,
  ...
}:

let
  atticPush = pkgs.attic-push;
  stateDir = "%h/.local/state/attic-push";
  stateDirAbs = "${config.home.homeDirectory}/.local/state/attic-push";

  # Wrapper para o `post-build-hook` do daemon (executado como root).
  # Reduz privilégios para o dono da fila antes de tocar no estado, de modo
  # que o daemon nunca grave arquivos de root no diretório do usuário nem
  # precise ler o token do Attic.
  #
  # Em NixOS, quem aponta o `post-build-hook` para este binário é o módulo
  # `modules/nixos/attic-push.nix`. Em Home Manager standalone, o
  # `sudo scripts/attic-hook.sh install` roda UMA VEZ (aponta o nix.conf para
  # o caminho estável em /nix/var/nix/gcroots/per-user/<user>) e a ativação
  # `attic-push-gcroot` abaixo mantém o alvo do symlink em dia a cada switch,
  # sem sudo.
  daemonHook = pkgs.attic-push-daemon-hook.override {
    user = config.home.username;
    home = config.home.homeDirectory;
    stateDir = stateDirAbs;
  };
in
{
  config = lib.mkIf (!isISO) {
    home = {
      packages = [
        pkgs.unstable.attic-client
        atticPush
        daemonHook
      ];

      activation = {
        # Enfileira a nova geração após a criação dos arquivos da geração.
        # Não faz upload durante a ativação do Home Manager.
        attic-push-enqueue = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          # Só enfileira onde o cliente Attic está autenticado; nos demais hosts
          # a fila ficaria presa tentando publicar sem token.
          if [[ -n ''${newGenPath:-} && -f "$HOME/.config/attic/config.toml" ]]; then
            $DRY_RUN_CMD env \
              ATTIC_PUSH_STATE_DIR="$HOME/.local/state/attic-push" \
              ${atticPush}/bin/attic-push-enqueue "$newGenPath" || true
          fi
        '';

        # Mantém a GC root ESTÁVEL do hook do daemon em dia a cada switch, sem sudo.
        # O /etc/nix/nix.conf aponta uma única vez (sudo, via scripts/attic-hook.sh
        # install) para /nix/var/nix/gcroots/per-user/<user>/attic-push-hook-daemon;
        # aqui só o alvo do symlink é atualizado para o pacote da geração atual.
        attic-push-gcroot = lib.hm.dag.entryAfter [ "attic-push-enqueue" ] ''
          root="/nix/var/nix/gcroots/per-user/${config.home.username}/attic-push-hook-daemon"
          if [ -d "$(dirname "$root")" ]; then
            $DRY_RUN_CMD ln -sfn "${daemonHook}" "$root"
          else
            echo "attic-push: $(dirname "$root") não existe;" \
              "rode 'sudo attic-hook.sh install' uma vez para criar (caminho estável)" >&2
          fi
        '';
      };
    };

    systemd.user = {
      paths.attic-push = {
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

      services.attic-push = {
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
            "ATTIC_PUSH_CACHE=attic:homelab"
          ];
        };
      };

      timers.attic-push = {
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
  };
}
