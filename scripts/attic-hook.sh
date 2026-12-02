#!/usr/bin/env bash
# Instala o post-build-hook do attic-push no daemon Nix/Lix de sistemas que
# não são NixOS (ex.: Debian no Nitro).
#
# O daemon executa o hook como root. Por isso o caminho configurado precisa
# ser imutável e pertencer ao Nix Store, e a closure precisa de uma GC root
# própria para não ser coletada quando a geração do Home Manager mudar.
#
# Uso:
#   sudo scripts/attic-hook.sh install [--hook CAMINHO]
#   sudo scripts/attic-hook.sh status
#   sudo scripts/attic-hook.sh test
#   sudo scripts/attic-hook.sh remove
#
# Rode `install` de novo depois de cada `home-manager switch` que reconstrua o
# pacote attic-push (o caminho no Nix Store muda a cada rebuild).
set -euo pipefail

readonly CONF="/etc/nix/nix.conf"
readonly GROOT="/nix/var/nix/gcroots/attic-push-hook"
readonly UNIT="nix-daemon.service"
readonly HOOK_NAME="attic-push-hook-daemon"

die() {
  echo "attic-hook: $*" >&2
  exit 1
}

log() {
  echo "attic-hook: $*"
}

usage() {
  cat <<'EOF'
Instala o post-build-hook do attic-push no daemon Nix/Lix (sistemas não-NixOS).

Uso:
  sudo scripts/attic-hook.sh install [--hook CAMINHO]
  sudo scripts/attic-hook.sh status
  sudo scripts/attic-hook.sh test
  sudo scripts/attic-hook.sh remove

Rode `install` de novo depois de cada `home-manager switch` que reconstrua o
pacote attic-push (o caminho no Nix Store muda a cada rebuild).
EOF
}

require_root() {
  [ "$(id -u)" -eq 0 ] || die "execute com sudo"
}

nix_bin() {
  command -v nix || die "comando 'nix' não encontrado no PATH"
}

resolve_hook() {
  local user="${SUDO_USER:-}"
  local home
  local resolved=""

  if [ -n "$user" ] && [ "$user" != "root" ]; then
    home="$(getent passwd "$user" | cut -d: -f6)"

    if [ -n "$home" ]; then
      resolved="$(readlink -f "$home/.nix-profile/bin/$HOOK_NAME" || true)"
    fi
  fi

  if [ -z "$resolved" ]; then
    die "não foi possível resolver o hook; informe com --hook /nix/store/.../bin/$HOOK_NAME"
  fi

  printf '%s\n' "$resolved"
}

effective_hook() {
  "$(nix_bin)" config show --store daemon 2>/dev/null |
    sed -n 's/^post-build-hook = //p'
}

wait_daemon() {
  for _ in $(seq 1 30); do
    if "$(nix_bin)" config show --store daemon >/dev/null 2>&1; then
      return 0
    fi
    sleep 0.5
  done

  die "o daemon não respondeu depois do restart"
}

restart_daemon() {
  systemctl restart "$UNIT"
  wait_daemon
}

set_conf_hook() {
  local hook="$1"
  local backup
  local tmp

  backup="$CONF.bak.$(date +%Y%m%d-%H%M%S)"
  cp -a "$CONF" "$backup"

  tmp="$(mktemp)"
  grep -vE '^[[:space:]]*post-build-hook[[:space:]]*=' "$CONF" > "$tmp" || true

  if [ -n "$hook" ]; then
    printf 'post-build-hook = %s\n' "$hook" >> "$tmp"
  fi

  install -m 0644 -o root -g root "$tmp" "$CONF"
  rm -f "$tmp"

  log "backup da configuração: $backup"
}

cmd_install() {
  local hook=""

  while [ "$#" -gt 0 ]; do
    case "$1" in
      --hook)
        hook="${2:-}"
        shift 2
        ;;
      *)
        die "argumento desconhecido: $1"
        ;;
    esac
  done

  if [ -z "$hook" ]; then
    hook="$(resolve_hook)"
  fi

  case "$hook" in
    /nix/store/*/bin/"$HOOK_NAME") ;;
    *)
      die "caminho inválido para o hook: '$hook' (esperado /nix/store/*/bin/$HOOK_NAME)"
      ;;
  esac

  [ -x "$hook" ] || die "hook não é executável: $hook"

  ln -sfn "$hook" "$GROOT"
  log "GC root: $GROOT -> $hook"

  set_conf_hook "$hook"
  restart_daemon

  local current
  current="$(effective_hook)"

  if [ "$current" != "$hook" ]; then
    die "configuração efetiva inesperada: '$current'"
  fi

  log "post-build-hook ativo: $current"
}

cmd_status() {
  local current
  current="$(effective_hook)"

  echo "post-build-hook efetivo: ${current:-<vazio>}"
  echo "GC root esperada:         $GROOT"

  if [ -L "$GROOT" ]; then
    echo "GC root atual:            $(readlink -f "$GROOT")"
  else
    echo "GC root atual:            <ausente>"
  fi

  if [ -z "$current" ]; then
    echo "situação: hook desativado"
  elif [ ! -e "$current" ]; then
    echo "situação: ATENÇÃO, o caminho configurado não existe mais"
    return 1
  elif [ -L "$GROOT" ] && [ "$(readlink -f "$GROOT")" != "$current" ]; then
    echo "situação: ATENÇÃO, a GC root aponta para outro caminho"
    return 1
  else
    echo "situação: hook ativo"
  fi
}

cmd_test() {
  local hook
  local output

  hook="$(effective_hook)"

  [ -n "$hook" ] || die "post-build-hook não está configurado; rode 'install' antes"
  [ -x "$hook" ] || die "hook não encontrado: $hook"

  if ! output="$(OUT_PATHS="$hook" "$hook" 2>&1)"; then
    die "hook falhou ao executar: $output"
  fi

  if ! grep -qF -e "enfileirado: $hook" -e "já enfileirado: $hook" <<< "$output"; then
    die "o hook não confirmou o enfileiramento: $output"
  fi

  log "hook OK: $hook foi enfileirado como o dono da fila"
}

cmd_remove() {
  set_conf_hook ""
  rm -f "$GROOT"
  restart_daemon

  log "post-build-hook removido (efetivo: '$(effective_hook)')"
}

main() {
  local cmd="${1:-}"

  case "$cmd" in
    install | status | remove | test) shift ;;
    -h | --help | help | "")
      usage
      exit 0
      ;;
    *)
      usage
      die "comando desconhecido: $cmd"
      ;;
  esac

  case "$cmd" in
    status)
      cmd_status
      ;;
    install)
      require_root
      [ -f "$CONF" ] || die "arquivo não encontrado: $CONF"
      cmd_install "$@"
      ;;
    remove)
      require_root
      [ -f "$CONF" ] || die "arquivo não encontrado: $CONF"
      cmd_remove
      ;;
    test)
      require_root
      cmd_test
      ;;
  esac
}

main "$@"
