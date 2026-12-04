#!/usr/bin/env bash
# Configura e audita o cliente Attic numa máquina.
#
# O token NUNCA é aceito por argumento (apareceria em `ps`): ele é lido do
# stdin. O script grava `~/.config/attic/config.toml` e `~/.config/nix/netrc`
# com modo 600 e confere se o servidor aceita o token antes de escrever.
#
# Uso:
#   scripts/attic-onboard.sh install < token.txt
#   scripts/attic-onboard.sh check
#   scripts/attic-onboard.sh server-cmd <host>
#
# Ver docs/ATTIC.md, seção "Tutorial: adicionar uma máquina nova".
set -euo pipefail

readonly CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
readonly ATTIC_CONFIG="$CONFIG_HOME/attic/config.toml"
readonly NETRC="$CONFIG_HOME/nix/netrc"
readonly STATE_DIR="${ATTIC_PUSH_STATE_DIR:-$HOME/.local/state/attic-push}"
readonly CACHE="attic:homelab"
readonly ENDPOINT="https://attic.jucalab.duckdns.org"
readonly NETRC_HOST="attic.jucalab.duckdns.org"
readonly LAN_URL="http://attic.home.lan"
readonly LAN_HOST="attic.home.lan"

die() {
  echo "attic-onboard: $*" >&2
  exit 1
}

log() {
  echo "attic-onboard: $*"
}

usage() {
  cat <<'EOF'
Configura e audita o cliente Attic (cache homelab).

Uso:
  scripts/attic-onboard.sh install < token.txt
      Lê o JWT do stdin, valida no servidor e grava config.toml + netrc (600).

  scripts/attic-onboard.sh check
      Audita token, permissões, fila e hook do daemon nesta máquina.

  scripts/attic-onboard.sh server-cmd HOST
      Imprime o comando que gera o token no servidor (almadocker).
EOF
}

file_mode() {
  stat -c '%a %U' "$1" 2>/dev/null || echo "ausente"
}

backup_file() {
  local path="$1"
  local backup

  [ -f "$path" ] || return 0

  backup="$path.bak.$(date +%Y%m%d-%H%M%S)"
  cp -p "$path" "$backup"
  chmod 600 "$backup"
  log "backup: $backup"
}

write_private() {
  local path="$1"
  local content="$2"
  local tmp

  mkdir -p "$(dirname "$path")"
  tmp="$(mktemp "$(dirname "$path")/.tmp.XXXXXX")"
  printf '%s' "$content" > "$tmp"
  chmod 600 "$tmp"
  mv -f "$tmp" "$path"
}

jwt_claim() {
  local token="$1"
  local claim="$2"
  local payload

  payload="${token#*.}"
  payload="${payload%%.*}"
  payload="${payload//-/+}"
  payload="${payload//_//}"

  case $((${#payload} % 4)) in
    2) payload="$payload==" ;;
    3) payload="$payload=" ;;
  esac

  printf '%s' "$payload" | base64 -d 2>/dev/null |
    sed -n "s/.*\"$claim\":\"\([^\"]*\)\".*/\1/p" || true
}

token_works() {
  local token="$1"
  local base

  for base in "$ENDPOINT" "$LAN_URL"; do
    if curl -fsS -m 10 -o /dev/null \
      -H "Authorization: Bearer $token" \
      "$base/homelab/nix-cache-info"; then
      return 0
    fi
  done

  return 1
}

cmd_install() {
  local token=""
  local sub=""

  IFS= read -r token || true
  token="${token//$'\r'/}"
  token="${token//[[:space:]]/}"

  [ -n "$token" ] || die "token vazio; passe o JWT via stdin (ex.: < token.txt)"

  case "$token" in
    eyJ*) ;;
    *) die "token inválido: esperado um JWT começando com 'eyJ'" ;;
  esac

  case "$token" in
    *[!A-Za-z0-9._-]*) die "token contém caracteres inesperados" ;;
  esac

  command -v attic >/dev/null 2>&1 || die "cliente 'attic' não encontrado no PATH"
  command -v curl >/dev/null 2>&1 || die "comando 'curl' não encontrado no PATH"

  sub="$(jwt_claim "$token" sub)"

  if ! token_works "$token"; then
    die "o servidor recusou o token (validade, permissão 'pull' em homelab ou endpoints $ENDPOINT / $LAN_URL)"
  fi

  log "token aceito pelo servidor${sub:+ (sub: $sub)}"

  backup_file "$ATTIC_CONFIG"
  backup_file "$NETRC"

  write_private "$ATTIC_CONFIG" "default-server = \"attic\"

[servers.attic]
endpoint = \"$ENDPOINT\"
token = \"$token\"
"

  write_private "$NETRC" "machine $LAN_HOST
  password $token

machine $NETRC_HOST
  password $token
"

  log "configurado: $ATTIC_CONFIG ($(file_mode "$ATTIC_CONFIG"))"
  log "configurado: $NETRC ($(file_mode "$NETRC"))"

  if attic cache info "$CACHE" >/dev/null 2>&1; then
    log "cache $CACHE acessível pelo cliente attic"
  else
    log "aviso: 'attic cache info $CACHE' falhou; confira o cliente antes do switch"
  fi

  cat <<'EOF'

Próximos passos:
  Home Manager standalone:
    home-manager switch --flake .#juca@<host>
    sudo ./scripts/attic-hook.sh install

  NixOS:
    sudo nixos-rebuild switch --flake .#<host>
EOF
}

cmd_check() {
  local status=0
  local hook=""
  local netrc_file=""
  local dir
  local count

  report() {
    printf '%-24s %s\n' "$1" "$2"
  }

  echo "== credenciais =="
  report "attic config.toml" "$(file_mode "$ATTIC_CONFIG")"
  report "netrc" "$(file_mode "$NETRC")"

  [ -f "$ATTIC_CONFIG" ] || status=1
  [ -f "$NETRC" ] || status=1

  if [ -f "$NETRC" ] && [ "$(stat -c '%a' "$NETRC")" != "600" ]; then
    report "atenção" "netrc deveria ter modo 600"
    status=1
  fi

  echo
  echo "== servidor =="
  if command -v attic >/dev/null 2>&1 && attic cache info "$CACHE" >/dev/null 2>&1; then
    report "attic cache info" "ok"
    attic cache info "$CACHE" 2>&1 |
      sed -n 's/^\( *Public:.*\)/  \1/p'
  else
    report "attic cache info" "falhou (token, rede ou servidor)"
    status=1
  fi

  echo
  echo "== nix =="
  netrc_file="$(
    { nix config show 2>/dev/null || true; } |
      sed -n 's/^netrc-file = //p'
  )"

  if [ -n "$netrc_file" ] && [ ! -f "$netrc_file" ]; then
    report "netrc-file do usuário" "$netrc_file (não existe)"
  else
    report "netrc-file do usuário" "${netrc_file:-<vazio>}"
  fi

  hook="$(
    { nix config show --store daemon 2>/dev/null || true; } |
      sed -n 's/^post-build-hook = //p'
  )"
  report "post-build-hook" "${hook:-<vazio>}"

  if [ -n "$hook" ] && [ ! -e "$hook" ]; then
    report "atenção" "o hook configurado não existe mais; rode attic-hook.sh install"
    status=1
  fi

  echo
  echo "== fila =="
  for dir in queue processing roots; do
    count="$(
      { find "$STATE_DIR/$dir" -mindepth 1 -maxdepth 1 \( -type f -o -type l \) 2>/dev/null || true; } |
        wc -l
    )"
    report "$dir" "$count"
  done

  return "$status"
}

cmd_server_cmd() {
  local host="${1:-}"

  [ -n "$host" ] || die "informe o nome do host (ex.: anubis)"

  case "$host" in
    *[!A-Za-z0-9._-]*) die "nome de host inválido: $host" ;;
  esac

  cat <<EOF
# no almadocker (ou via: ssh alma-root)
podman exec attic atticadm -f /etc/attic/server.toml \\
  make-token --sub $host --validity 1y --pull homelab --push homelab \\
  > token.txt

# no cliente
scripts/attic-onboard.sh install < token.txt
EOF
}

main() {
  local cmd="${1:-}"

  case "$cmd" in
    install) shift ;;
    check) shift ;;
    server-cmd | server_cmd) shift ;;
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
    install) cmd_install "$@" ;;
    check) cmd_check "$@" ;;
    server-cmd | server_cmd) cmd_server_cmd "$@" ;;
  esac
}

main "$@"
