#!/usr/bin/env bash
# Instala o post-build-hook do attic-push no daemon Nix/Lix de sistemas que
# não são NixOS (ex.: Debian no Nitro).
#
# O daemon executa o hook como root. Por isso o caminho configurado precisa
# ser imutável e pertencer ao Nix Store, e a closure precisa de uma GC root
# própria para não ser coletada quando a geração do Home Manager mudar.
#
# Modelo do caminho estável (sem sudo recorrente):
#   - O `/etc/nix/nix.conf` aponta UMA VEZ (sudo) para
#     `/nix/var/nix/gcroots/per-user/<user>/attic-push-hook-daemon/bin/<hook>`.
#   - Esse symlink é a GC root e o Home Manager o atualiza a cada switch
#     (ativação `attic-push-gcroot` em `modules/home-manager/attic-push.nix`),
#     apontando sempre para o pacote da geração atual — sem sudo.
#   - Trade-off conhecido: com o symlink controlado pelo usuário, o usuário
#     pode trocar qual binário do Store o daemon executa como root. Em
#     máquinas onde o usuário já é admin (tem sudo), o risco não aumenta.
#
# Além do hook, `install` aponta `netrc-file` do daemon para
# `~/.config/nix/netrc` (quando o arquivo existe). Assim o daemon — e builds
# disparados como root — conseguem baixar da cache privada sem duplicar o
# token. `remove` só desfaz o que este script instalou.
#
# Uso:
#   sudo scripts/attic-hook.sh install [--hook CAMINHO]   # 1ª vez / migração
#   scripts/attic-hook.sh status                          # sem sudo
#   sudo scripts/attic-hook.sh test
#   sudo scripts/attic-hook.sh remove
#
# Depois da instalação inicial, os switches do Home Manager mantêm a GC root
# em dia automaticamente; não é preciso rodar `install` de novo.
set -euo pipefail

readonly CONF="/etc/nix/nix.conf"
readonly UNIT="nix-daemon.service"
readonly HOOK_NAME="attic-push-hook-daemon"
# Raiz antiga (caminho no Store direto no nix.conf); removida na migração.
readonly LEGACY_ROOT="/nix/var/nix/gcroots/attic-push-hook"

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

O /etc/nix/nix.conf aponta (uma única vez, com sudo) para um caminho ESTÁVEL
em /nix/var/nix/gcroots/per-user/<user>/attic-push-hook-daemon. A partir daí,
o Home Manager atualiza o alvo desse symlink a cada switch — sem sudo.

Uso:
  sudo scripts/attic-hook.sh install [--hook CAMINHO]   # 1ª vez / migração
  scripts/attic-hook.sh status                          # sem sudo
  sudo scripts/attic-hook.sh test
  sudo scripts/attic-hook.sh remove
EOF
}

require_root() {
  [ "$(id -u)" -eq 0 ] || die "execute com sudo"
}

nix_bin() {
  command -v nix || die "comando 'nix' não encontrado no PATH"
}

queue_user() {
  local user="${SUDO_USER:-${USER:-}}"

  if [ -z "$user" ] || [ "$user" = "root" ]; then
    user="$(logname 2>/dev/null || true)"
  fi

  [ -n "$user" ] || die "não foi possível identificar o usuário dono da fila"

  printf '%s\n' "$user"
}

queue_home() {
  getent passwd "$(queue_user)" | cut -d: -f6
}

resolve_hook() {
  local user home resolved=""

  user="$(queue_user)"

  if [ -n "$user" ]; then
    home="$(queue_home)"

    if [ -n "$home" ]; then
      resolved="$(readlink -f "$home/.nix-profile/bin/$HOOK_NAME" || true)"
    fi
  fi

  if [ -z "$resolved" ]; then
    die "não foi possível resolver o hook; informe com --hook /nix/store/.../bin/$HOOK_NAME"
  fi

  printf '%s\n' "$resolved"
}

# GC root estável (symlink controlado pelo usuário) -> diretório do pacote.
stable_root() {
  printf '/nix/var/nix/gcroots/per-user/%s/attic-push-hook-daemon\n' "$(queue_user)"
}

# Caminho que vai no /etc/nix/nix.conf (estável; nunca muda).
stable_hook() {
  printf '%s/bin/%s\n' "$(stable_root)" "$HOOK_NAME"
}

resolve_netrc() {
  printf '%s\n' "$(queue_home)/.config/nix/netrc"
}

effective_hook() {
  "$(nix_bin)" config show --store daemon 2>/dev/null |
    sed -n 's/^post-build-hook = //p'
}

effective_netrc() {
  "$(nix_bin)" config show --store daemon 2>/dev/null |
    sed -n 's/^netrc-file = //p'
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

set_conf() {
  local backup
  local key_pattern=""
  local tmp
  local key
  local value
  local keys=()
  local values=()

  while [ "$#" -ge 2 ]; do
    keys+=("$1")
    values+=("$2")
    key_pattern="${key_pattern:+$key_pattern|}${1//./\\.}"
    shift 2
  done

  [ "${#keys[@]}" -gt 0 ] || die "set_conf sem pares chave/valor"

  backup="$CONF.bak.$(date +%Y%m%d-%H%M%S)"
  cp -a "$CONF" "$backup"

  tmp="$(mktemp)"
  grep -vE "^[[:space:]]*(${key_pattern})[[:space:]]*=" "$CONF" > "$tmp" || true

  local i
  for i in "${!keys[@]}"; do
    value="${values[$i]}"
    key="${keys[$i]}"

    if [ -n "$value" ]; then
      printf '%s = %s\n' "$key" "$value" >> "$tmp"
    fi
  done

  install -m 0644 -o root -g root "$tmp" "$CONF"
  rm -f "$tmp"

  log "backup da configuração: $backup"
}

cmd_install() {
  local hook=""
  local netrc
  local user
  local perdir
  local stable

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

  user="$(queue_user)"
  perdir="/nix/var/nix/gcroots/per-user/$user"
  stable="$(stable_hook)"

  # O diretório per-user precisa pertencer ao usuário: é ele (via HM) quem
  # atualiza a GC root nos switches seguintes.
  if [ ! -d "$perdir" ]; then
    install -d -m 0755 -o "$user" -g "$(id -gn "$user")" "$perdir" ||
      die "não foi possível criar $perdir"
  fi

  # GC root estável -> diretório do pacote do hook da geração atual.
  ln -sfn "$(dirname "$(dirname "$hook")")" "$(stable_root)"
  log "GC root: $(stable_root) -> $(readlink "$(stable_root)")"

  if [ -L "$LEGACY_ROOT" ]; then
    rm -f "$LEGACY_ROOT"
    log "raiz legada removida: $LEGACY_ROOT"
  fi

  netrc="$(resolve_netrc)"

  if [ -f "$netrc" ]; then
    set_conf "post-build-hook" "$stable" "netrc-file" "$netrc"
  else
    log "aviso: $netrc não existe; o daemon não terá credencial de pull até o onboarding"
    set_conf "post-build-hook" "$stable"
  fi

  restart_daemon

  local current
  current="$(effective_hook)"

  if [ "$current" != "$stable" ]; then
    die "configuração efetiva inesperada: '$current' (esperado '$stable')"
  fi

  if [ -n "$netrc" ]; then
    local current_netrc
    current_netrc="$(effective_netrc)"

    if [ "$current_netrc" != "$netrc" ]; then
      die "netrc-file efetivo inesperado: '$current_netrc'"
    fi
  fi

  log "post-build-hook ativo (estável): $current"
  log "a partir de agora o Home Manager atualiza a GC root em cada switch — sem sudo"
}

cmd_status() {
  local current
  local netrc
  local stable
  local root_target=""
  local profile_pkg=""
  local rc=0

  current="$(effective_hook)"
  netrc="$(effective_netrc)"
  stable="$(stable_hook)"

  if [ -L "$(stable_root)" ]; then
    root_target="$(readlink -f "$(stable_root)")"
  fi

  profile_pkg="$(dirname "$(dirname "$(resolve_hook 2>/dev/null || true)")")"

  echo "post-build-hook efetivo: ${current:-<vazio>}"
  echo "caminho estável:         $stable"
  echo "netrc-file efetivo:      ${netrc:-<vazio>}"
  echo "GC root:                 $(stable_root) -> ${root_target:-<ausente>}"

  if [ -z "$current" ]; then
    echo "situação: hook desativado"
    return 1
  fi

  if [ "$current" != "$stable" ]; then
    echo "situação: ATENÇÃO, nix.conf aponta direto para o Store; rode 'sudo attic-hook.sh install' uma vez para migrar ao caminho estável"
    rc=1
  elif [ -z "$root_target" ]; then
    echo "situação: ATENÇÃO, GC root ausente; rode 'sudo attic-hook.sh install' ou faça um switch do HM"
    rc=1
  elif [ "$root_target" != "$profile_pkg" ]; then
    echo "situação: ATENÇÃO, GC root desatualizada ($root_target != $profile_pkg); faça um switch do HM ou rode 'sudo attic-hook.sh install'"
    rc=1
  else
    echo "situação: hook ativo e GC root em dia (atualização automática pelo HM)"
  fi

  if [ -z "$netrc" ]; then
    echo "pull do daemon:           sem credencial (cache privada exige token)"
  elif [ ! -f "$netrc" ]; then
    echo "pull do daemon:           ATENÇÃO, $netrc não existe"
    rc=1
  else
    echo "pull do daemon:           credencial em $netrc"
  fi

  return "$rc"
}

cmd_test() {
  local hook
  local store_hook
  local output

  hook="$(effective_hook)"

  [ -n "$hook" ] || die "post-build-hook não está configurado; rode 'install' antes"
  [ -x "$hook" ] || die "hook não encontrado: $hook"

  store_hook="$(resolve_hook)"

  if ! output="$(OUT_PATHS="$store_hook" "$hook" 2>&1)"; then
    die "hook falhou ao executar: $output"
  fi

  if ! grep -qF -e "enfileirado: $store_hook" -e "já enfileirado: $store_hook" <<< "$output"; then
    die "o hook não confirmou o enfileiramento: $output"
  fi

  log "hook OK: $store_hook foi enfileirado como o dono da fila"
}

cmd_remove() {
  local netrc
  netrc="$(effective_netrc)"

  # Só remove a credencial que este script instalou.
  if [ -n "$netrc" ] && [ "$netrc" = "$(resolve_netrc)" ]; then
    set_conf "post-build-hook" "" "netrc-file" ""
  else
    set_conf "post-build-hook" ""
  fi

  rm -f "$(stable_root)" "$LEGACY_ROOT"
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
