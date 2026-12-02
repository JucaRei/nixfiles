{
  writeShellApplication,
  symlinkJoin,
  coreutils,
  util-linux,
  nix,
  attic-client,
}:

let
  enqueue = writeShellApplication {
    name = "attic-push-enqueue";
    runtimeInputs = [
      coreutils
      util-linux
      nix
    ];

    text = ''
      STATE_DIR="''${ATTIC_PUSH_STATE_DIR:-/var/lib/attic-push}"
      QUEUE_DIR="$STATE_DIR/queue"
      ROOTS_DIR="$STATE_DIR/roots"
      PROCESSING_DIR="$STATE_DIR/processing"

      log() {
        echo "attic-push-enqueue: $*" >&2
      }

      if [ "$#" -eq 0 ]; then
        log "nenhum caminho informado"
        exit 0
      fi

      mkdir -p "$QUEUE_DIR" "$ROOTS_DIR" "$PROCESSING_DIR"

      exec 9>"$STATE_DIR/queue.lock"
      flock 9

      for out in "$@"; do
        case "$out" in
          /nix/store/*) ;;
          *)
            log "caminho ignorado: $out"
            continue
            ;;
        esac

        if [ ! -e "$out" ]; then
          log "caminho inexistente: $out"
          continue
        fi

        base="''${out##*/}"
        root="$ROOTS_DIR/$base"
        queued="$QUEUE_DIR/$base"
        processing="$PROCESSING_DIR/$base"

        if [ -e "$queued" ] || [ -e "$processing" ]; then
          log "já enfileirado: $out"
          continue
        fi

        tmp=$(mktemp "$STATE_DIR/.tmp.XXXXXX") || {
          log "falha ao criar entrada temporária"
          continue
        }

        if ! printf '%s\n' "$out" > "$tmp"; then
          rm -f -- "$tmp"
          log "falha ao gravar $out"
          continue
        fi

        created_root=0

        if [ ! -e "$root" ] && [ ! -L "$root" ]; then
          if ! nix-store --add-root "$root" --indirect --realise "$out" >/dev/null 2>&1; then
            rm -f -- "$tmp" "$root"
            log "falha ao criar GC root para $out"
            continue
          fi
          created_root=1
        fi

        if ! mv -- "$tmp" "$queued"; then
          rm -f -- "$tmp"

          if [ "$created_root" -eq 1 ] &&
             [ ! -e "$queued" ] &&
             [ ! -e "$processing" ]; then
            rm -f -- "$root"
          fi

          log "falha ao enfileirar $out"
        else
          log "enfileirado: $out"
        fi
      done
    '';
  };

  hook = writeShellApplication {
    name = "attic-push-hook";
    runtimeInputs = [ enqueue ];

    text = ''
      log() {
        echo "attic-push-hook: $*" >&2
      }

      # O post-build-hook nunca deve interromper uma build.
      read -r -a outputs <<< "''${OUT_PATHS:-}" || true

      if [ "''${#outputs[@]}" -gt 0 ]; then
        log "enfileirando ''${#outputs[@]} caminho(s) em ''${ATTIC_PUSH_STATE_DIR:-/var/lib/attic-push}"

        if ! attic-push-enqueue "''${outputs[@]}"; then
          log "falha ao enfileirar saídas"
        fi
      fi

      exit 0
    '';
  };

  worker = writeShellApplication {
    name = "attic-push-worker";
    runtimeInputs = [
      coreutils
      util-linux
      attic-client
    ];

    text = ''
      STATE_DIR="''${ATTIC_PUSH_STATE_DIR:-/var/lib/attic-push}"
      QUEUE_DIR="$STATE_DIR/queue"
      ROOTS_DIR="$STATE_DIR/roots"
      PROCESSING_DIR="$STATE_DIR/processing"
      ATTIC_CACHE="''${ATTIC_PUSH_CACHE-attic:homelab}"

      log() {
        echo "attic-push-worker: $*" >&2
      }

      if [ -z "$ATTIC_CACHE" ]; then
        log "ATTIC_PUSH_CACHE está vazio"
        exit 1
      fi

      mkdir -p "$QUEUE_DIR" "$ROOTS_DIR" "$PROCESSING_DIR"

      # Um único worker pode processar a fila por vez.
      exec 8>"$STATE_DIR/worker.lock"

      if ! flock -n 8; then
        log "outro worker já está em execução"
        exit 0
      fi

      # Lock compartilhado com o processo de enqueue.
      exec 9>"$STATE_DIR/queue.lock"

      discard_entry() {
        local processing_path="$1"
        local root_path="$2"
        local queued_path="$3"

        flock 9
        rm -f -- "$processing_path"

        if [ ! -e "$queued_path" ]; then
          rm -f -- "$root_path"
        fi

        flock -u 9
      }

      had_failure=0

      # Recupera entradas interrompidas.
      flock 9

      for entry in "$PROCESSING_DIR"/*; do
        [ -f "$entry" ] || continue

        base="''${entry##*/}"
        queued="$QUEUE_DIR/$base"

        if [ ! -e "$queued" ]; then
          if ! mv -- "$entry" "$queued"; then
            log "falha ao recuperar $base"
            had_failure=1
          fi
        else
          rm -f -- "$entry"
        fi
      done

      # Remove GC roots órfãs deixadas por interrupções no enqueue.
      for root in "$ROOTS_DIR"/*; do
        [ -e "$root" ] || [ -L "$root" ] || continue

        base="''${root##*/}"

        if [ ! -e "$QUEUE_DIR/$base" ] &&
           [ ! -e "$PROCESSING_DIR/$base" ]; then
          rm -f -- "$root"
          log "GC root órfã removida: $base"
        fi
      done

      flock -u 9

      for entry in "$QUEUE_DIR"/*; do
        [ -f "$entry" ] || continue

        base="''${entry##*/}"
        processing="$PROCESSING_DIR/$base"
        root="$ROOTS_DIR/$base"
        queued="$QUEUE_DIR/$base"

        # Reserva a entrada atomicamente.
        flock 9

        if [ ! -f "$entry" ]; then
          flock -u 9
          continue
        fi

        if ! mv -- "$entry" "$processing"; then
          flock -u 9
          log "falha ao reservar $base"
          had_failure=1
          continue
        fi

        flock -u 9

        store_path=""
        IFS= read -r store_path < "$processing" || true

        case "$store_path" in
          /nix/store/*) ;;
          *)
            log "entrada inválida: $base"
            discard_entry "$processing" "$root" "$queued"
            continue
            ;;
        esac

        if [ ! -e "$store_path" ]; then
          log "caminho não existe mais: $store_path"
          discard_entry "$processing" "$root" "$queued"
          continue
        fi

        # Sem --ignore-upstream-cache-filter: o Attic ignora caminhos que já
        # estão assinados por um cache upstream (ex.: cache.nixos.org).
        if attic push "$ATTIC_CACHE" "$store_path"; then
          flock 9

          rm -f -- "$processing"

          if [ ! -e "$queued" ]; then
            rm -f -- "$root"
          fi

          flock -u 9
          log "publicado: $store_path"
        else
          # Mantém processing e GC root para a próxima tentativa.
          log "falha ao publicar: $store_path"
          had_failure=1
        fi
      done

      exit "$had_failure"
    '';
  };

in
symlinkJoin {
  name = "attic-push";
  paths = [
    enqueue
    hook
    worker
  ];
}
