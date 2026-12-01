{
  writeShellApplication,
  symlinkJoin,
  coreutils,
  util-linux,
  nix,
  attic-client,
}:

let
  hook = writeShellApplication {
    name = "attic-push-hook";
    runtimeInputs = [
      coreutils
      util-linux
      nix
    ];

    text = ''
      STATE_DIR=/var/lib/attic-push
      QUEUE_DIR="$STATE_DIR/queue"
      ROOTS_DIR="$STATE_DIR/roots"
      PROCESSING_DIR="$STATE_DIR/processing"

      log() {
        echo "attic-push-hook: $*" >&2
      }

      # O hook nunca deve interromper builds.
      if ! mkdir -p "$QUEUE_DIR" "$ROOTS_DIR" "$PROCESSING_DIR"; then
        log "não foi possível preparar os diretórios"
        exit 0
      fi

      if ! exec 9>"$STATE_DIR/lock"; then
        log "não foi possível abrir o lock"
        exit 0
      fi

      if ! flock 9; then
        log "não foi possível adquirir o lock"
        exit 0
      fi

      read -r -a outputs <<< "''${OUT_PATHS:-}"

      for out in "''${outputs[@]}"; do
        case "$out" in
          /nix/store/*) ;;
          *)
            log "caminho ignorado: $out"
            continue
            ;;
        esac

        base="''${out##*/}"
        root="$ROOTS_DIR/$base"
        queued="$QUEUE_DIR/$base"
        processing="$PROCESSING_DIR/$base"

        # Cria uma GC root antes de registrar o caminho na fila.
        if [ ! -e "$root" ] && [ ! -L "$root" ]; then
          if ! nix-store --add-root "$root" --indirect --realise "$out" >/dev/null 2>&1; then
            log "falha ao criar GC root para $out"
            continue
          fi
        fi

        # Um caminho já enfileirado ou em publicação não precisa
        # de outra entrada simultânea.
        if [ -e "$queued" ] || [ -e "$processing" ]; then
          continue
        fi

        tmp=$(mktemp "$STATE_DIR/.tmp.XXXXXX") || {
          log "falha ao criar entrada temporária"
          continue
        }

        if ! printf '%s\n' "$out" > "$tmp"; then
          rm -f "$tmp"
          log "falha ao gravar $out"
          continue
        fi

        if ! mv "$tmp" "$queued"; then
          rm -f "$tmp"
          log "falha ao enfileirar $out"
        fi
      done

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
      STATE_DIR=/var/lib/attic-push
      QUEUE_DIR="$STATE_DIR/queue"
      ROOTS_DIR="$STATE_DIR/roots"
      PROCESSING_DIR="$STATE_DIR/processing"

      log() {
        echo "attic-push-worker: $*" >&2
      }

      mkdir -p "$QUEUE_DIR" "$ROOTS_DIR" "$PROCESSING_DIR"

      exec 9>"$STATE_DIR/lock"

      # Recupera entradas deixadas em processamento por uma
      # interrupção ou falha anterior.
      flock 9

      for entry in "$PROCESSING_DIR"/*; do
        [ -f "$entry" ] || continue

        base="''${entry##*/}"
        queued="$QUEUE_DIR/$base"

        if [ ! -e "$queued" ]; then
          mv "$entry" "$queued"
        else
          rm -f "$entry"
        fi
      done

      flock -u 9

      for entry in "$QUEUE_DIR"/*; do
        [ -f "$entry" ] || continue

        base="''${entry##*/}"
        processing="$PROCESSING_DIR/$base"
        root="$ROOTS_DIR/$base"

        # Reserva a entrada atomicamente, sem manter o lock
        # durante a comunicação com o servidor Attic.
        flock 9

        if [ ! -f "$entry" ]; then
          flock -u 9
          continue
        fi

        if ! mv "$entry" "$processing"; then
          flock -u 9
          continue
        fi

        flock -u 9

        IFS= read -r store_path < "$processing" || true

        case "$store_path" in
          /nix/store/*) ;;
          *)
            log "entrada inválida: $base"
            continue
            ;;
        esac

        if attic push transpeed:homelab "$store_path"; then
          flock 9

          rm -f "$processing"

          # Só libera a GC root se nenhuma nova entrada
          # para o mesmo caminho tiver sido criada.
          if [ ! -e "$QUEUE_DIR/$base" ]; then
            rm -f "$root"
          fi

          flock -u 9
          log "publicado: $store_path"
        else
          # Mantém a entrada em processing para nova tentativa.
          # A próxima execução do worker irá recuperá-la.
          log "falha ao publicar: $store_path"
        fi
      done

      exit 0
    '';
  };

in
symlinkJoin {
  name = "attic-push";
  paths = [
    hook
    worker
  ];
}
