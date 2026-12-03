# post-build-hook para o daemon Nix/Lix.
#
# O daemon executa o hook como root, mas a fila pertence ao usuário. Este
# wrapper reduz privilégios com `setpriv` (sem PAM) antes de enfileirar, para
# que o daemon nunca grave arquivos de root no estado do usuário nem precise
# ler o token do Attic.
#
# Se a máquina ainda não tem token (`tokenFile`), o hook não enfileira nada:
# sem isso o worker falharia em toda tentativa e a entrada ficaria presa em
# `processing` segurando uma GC root para sempre.
{
  lib,
  writeShellApplication,
  coreutils,
  util-linux,
  attic-push,
  user ? "juca",
  home ? "/home/juca",
  stateDir ? "/home/juca/.local/state/attic-push",
  tokenFile ? "${home}/.config/attic/config.toml",
}:

writeShellApplication {
  name = "attic-push-hook-daemon";
  runtimeInputs = [
    coreutils
    util-linux
  ];

  text = ''
    export HOME=${lib.escapeShellArg home}
    export ATTIC_PUSH_STATE_DIR=${lib.escapeShellArg stateDir}

    # Enfileirar sem token deixaria a entrada presa em `processing` (o worker
    # tenta de novo a cada 5 min) e a GC root correspondente nunca seria
    # liberada. O hook só age onde o cliente Attic está autenticado.
    if [ ! -f ${lib.escapeShellArg tokenFile} ]; then
      echo "attic-push-hook-daemon: sem token em ${tokenFile}; build não será publicada" >&2
      exit 0
    fi

    if [ "$(id -u)" -eq 0 ]; then
      uid=$(id -u ${lib.escapeShellArg user})
      gid=$(id -g ${lib.escapeShellArg user})

      exec ${lib.getExe' util-linux "setpriv"} \
        --reuid="$uid" --regid="$gid" --init-groups \
        ${attic-push}/bin/attic-push-hook
    fi

    exec ${attic-push}/bin/attic-push-hook
  '';
}
