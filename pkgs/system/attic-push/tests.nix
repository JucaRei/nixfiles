# Testes herméticos do pacote attic-push (enqueue, hook e worker).
#
# Executar com: nix build .#attic-push-tests
#
# `attic` e `nix-store` são substituídos por stubs para que a fila possa ser
# exercitada sem daemon, sem rede e sem token.
{
  lib,
  runCommand,
  writeShellApplication,
  symlinkJoin,
  coreutils,
  util-linux,
  bash,
  gnugrep,
}:

let
  fakeAttic = writeShellApplication {
    name = "attic";

    text = ''
      printf 'attic %s\n' "$*" >> "$ATTIC_TEST_LOG"

      if [ "''${ATTIC_TEST_FAIL:-0}" = "1" ]; then
        echo "attic: falha simulada" >&2
        exit 1
      fi
    '';
  };

  fakeNix = writeShellApplication {
    name = "nix-store";

    text = ''
      root=""
      realise=""

      while [ "$#" -gt 0 ]; do
        case "$1" in
          --add-root)
            root="$2"
            shift 2
            ;;
          --realise)
            realise="$2"
            shift 2
            ;;
          *)
            shift
            ;;
        esac
      done

      if [ -z "$root" ] || [ -z "$realise" ]; then
        echo "nix-store (stub): argumentos inesperados" >&2
        exit 1
      fi

      ln -sfn "$realise" "$root"
    '';
  };

  atticPush = import ./default.nix {
    inherit
      writeShellApplication
      symlinkJoin
      coreutils
      util-linux
      ;
    nix = fakeNix;
    attic-client = fakeAttic;
  };

  daemonHook = import ./hook-daemon.nix {
    inherit
      lib
      writeShellApplication
      coreutils
      util-linux
      ;
    attic-push = atticPush;
    user = "juca";
    home = "/tmp/attic-push-daemon-test/home";
    stateDir = "/tmp/attic-push-daemon-test/state";
  };

  pathA = coreutils;
  pathB = util-linux;
in
runCommand "attic-push-tests"
  {
    nativeBuildInputs = [
      bash
      coreutils
      gnugrep
      util-linux
    ];

    inherit
      atticPush
      daemonHook
      pathA
      pathB
      ;
  }
  ''
    set -euo pipefail

    export HOME="$TMPDIR/home"
    export ATTIC_PUSH_STATE_DIR="$TMPDIR/state"
    export ATTIC_TEST_LOG="$TMPDIR/attic.log"
    mkdir -p "$HOME"

    STATE="$ATTIC_PUSH_STATE_DIR"
    QUEUE="$STATE/queue"
    ROOTS="$STATE/roots"
    PROCESSING="$STATE/processing"

    fail() {
      echo "FALHOU: $*" >&2
      exit 1
    }

    reset_state() {
      rm -rf "$STATE" "$ATTIC_TEST_LOG"
      mkdir -p "$STATE"
    }

    count_entries() {
      find "$1" -mindepth 1 -maxdepth 1 2>/dev/null | wc -l
    }

    # ------------------------------------------------------------------
    echo "== hook captura múltiplos OUT_PATHS =="
    reset_state

    OUT_PATHS="$pathA $pathB" "$atticPush/bin/attic-push-hook"

    [ "$(count_entries "$QUEUE")" -eq 2 ] || fail "hook deveria enfileirar 2 caminhos"
    [ "$(count_entries "$ROOTS")" -eq 2 ] || fail "hook deveria criar 2 GC roots"
    grep -qx "$pathA" "$QUEUE/$(basename "$pathA")" || fail "entrada de pathA inválida"
    grep -qx "$pathB" "$QUEUE/$(basename "$pathB")" || fail "entrada de pathB inválida"

    # ------------------------------------------------------------------
    echo "== hook do daemon usa o estado embutido =="
    rm -rf /tmp/attic-push-daemon-test
    mkdir -p /tmp/attic-push-daemon-test/home/.config/attic
    : > /tmp/attic-push-daemon-test/home/.config/attic/config.toml

    OUT_PATHS="$pathA" "$daemonHook/bin/attic-push-hook-daemon"

    [ -f "/tmp/attic-push-daemon-test/state/queue/$(basename "$pathA")" ] ||
      fail "hook do daemon deveria enfileirar no stateDir embutido"

    # ------------------------------------------------------------------
    echo "== hook do daemon não enfileira host sem token =="
    rm -rf /tmp/attic-push-daemon-test
    mkdir -p /tmp/attic-push-daemon-test/home

    if ! OUT_PATHS="$pathA" "$daemonHook/bin/attic-push-hook-daemon" 2> "$TMPDIR/sem-token.log"; then
      fail "hook do daemon não deve falhar quando o token não existe"
    fi

    grep -q "sem token" "$TMPDIR/sem-token.log" ||
      fail "hook do daemon deveria avisar sobre o token ausente"
    [ ! -e "/tmp/attic-push-daemon-test/state/queue/$(basename "$pathA")" ] ||
      fail "hook do daemon não deveria enfileirar sem token"
    [ ! -e "/tmp/attic-push-daemon-test/state/roots/$(basename "$pathA")" ] ||
      fail "hook do daemon não deveria criar GC root sem token"

    rm -rf /tmp/attic-push-daemon-test

    # ------------------------------------------------------------------
    echo "== worker publica sem filtro desativado =="
    ATTIC_PUSH_CACHE=attic:homelab "$atticPush/bin/attic-push-worker"

    [ "$(count_entries "$QUEUE")" -eq 0 ] || fail "fila deveria estar vazia"
    [ "$(count_entries "$PROCESSING")" -eq 0 ] || fail "processing deveria estar vazio"
    [ "$(count_entries "$ROOTS")" -eq 0 ] || fail "GC roots deveriam ter sido removidas"
    grep -q -- "--ignore-upstream-cache-filter" "$ATTIC_TEST_LOG" &&
      fail "worker não deve usar --ignore-upstream-cache-filter"
    grep -qx "attic push attic:homelab $pathA" "$ATTIC_TEST_LOG" ||
      fail "worker deveria publicar $pathA em attic:homelab"
    grep -qx "attic push attic:homelab $pathB" "$ATTIC_TEST_LOG" ||
      fail "worker deveria publicar $pathB em attic:homelab"

    # ------------------------------------------------------------------
    echo "== falha do Attic preserva fila e GC root =="
    reset_state
    OUT_PATHS="$pathA" "$atticPush/bin/attic-push-hook"

    if ATTIC_TEST_FAIL=1 "$atticPush/bin/attic-push-worker"; then
      fail "worker deveria sair com erro quando o Attic falha"
    fi

    [ "$(count_entries "$PROCESSING")" -eq 1 ] || fail "entrada deveria continuar em processing"
    [ "$(count_entries "$ROOTS")" -eq 1 ] || fail "GC root deveria ser preservada"

    # ------------------------------------------------------------------
    echo "== worker recupera item interrompido em processing =="
    : > "$ATTIC_TEST_LOG"
    "$atticPush/bin/attic-push-worker"

    [ "$(count_entries "$PROCESSING")" -eq 0 ] || fail "processing deveria ficar vazio após recuperação"
    [ "$(count_entries "$ROOTS")" -eq 0 ] || fail "GC root deveria ser removida após sucesso"
    grep -qx "attic push attic:homelab $pathA" "$ATTIC_TEST_LOG" ||
      fail "item recuperado deveria ter sido publicado"

    # ------------------------------------------------------------------
    echo "== worker não roda em paralelo =="
    reset_state
    OUT_PATHS="$pathA" "$atticPush/bin/attic-push-hook"
    : > "$ATTIC_TEST_LOG"

    flock "$STATE/worker.lock" sleep 5 &
    holder=$!
    sleep 0.3

    "$atticPush/bin/attic-push-worker" 2> "$TMPDIR/concorrente.log"
    grep -q "outro worker já está em execução" "$TMPDIR/concorrente.log" ||
      fail "segundo worker deveria recusar a execução"

    kill "$holder" 2>/dev/null || true
    wait "$holder" 2>/dev/null || true

    [ "$(count_entries "$QUEUE")" -eq 1 ] || fail "fila não deveria ser consumida pelo segundo worker"
    [ ! -s "$ATTIC_TEST_LOG" ] || fail "segundo worker não deveria chamar o Attic"

    # ------------------------------------------------------------------
    echo "== entradas inválidas são descartadas =="
    reset_state
    mkdir -p "$QUEUE"
    printf '/etc/passwd\n' > "$QUEUE/entrada-invalida"
    printf '/nix/store/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa-nao-existe\n' > "$QUEUE/inexistente"

    "$atticPush/bin/attic-push-worker"

    [ "$(count_entries "$QUEUE")" -eq 0 ] || fail "fila deveria estar vazia"
    [ "$(count_entries "$PROCESSING")" -eq 0 ] || fail "processing deveria estar vazio"
    [ ! -s "$ATTIC_TEST_LOG" ] || fail "entradas inválidas não deveriam chamar o Attic"

    # ------------------------------------------------------------------
    echo "== cache vazio é recusado =="
    reset_state

    if ATTIC_PUSH_CACHE="" "$atticPush/bin/attic-push-worker" 2> "$TMPDIR/cache.log"; then
      fail "worker deveria recusar cache vazio"
    fi
    grep -q "ATTIC_PUSH_CACHE está vazio" "$TMPDIR/cache.log" ||
      fail "mensagem de cache vazio ausente"

    echo "todos os testes de attic-push passaram"
    touch "$out"
  ''
