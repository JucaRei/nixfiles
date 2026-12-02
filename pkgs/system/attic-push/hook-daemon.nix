# post-build-hook para o daemon Nix/Lix.
#
# O daemon executa o hook como root, mas a fila pertence ao usuário. Este
# wrapper reduz privilégios com `setpriv` (sem PAM) antes de enfileirar, para
# que o daemon nunca grave arquivos de root no estado do usuário nem precise
# ler o token do Attic.
{
  lib,
  writeShellApplication,
  coreutils,
  util-linux,
  attic-push,
  user ? "juca",
  home ? "/home/juca",
  stateDir ? "/home/juca/.local/state/attic-push",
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
