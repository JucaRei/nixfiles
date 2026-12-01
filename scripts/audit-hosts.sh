#!/usr/bin/env bash
# audit-hosts.sh — avalia todas as configurações do flake sem construir nada.
#
# Uso:
#   ./scripts/audit-hosts.sh [--skip-iso]
#
# Saída: uma linha por host avaliado. Qualquer erro de avaliação faz o script
# terminar com código 1, mostrando as primeiras linhas do erro.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$REPO_ROOT"

SKIP_ISO=0
for arg in "$@"; do
  case "$arg" in
    --skip-iso) SKIP_ISO=1 ;;
    -h|--help)
      sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      printf 'Opção desconhecida: %s\n' "$arg" >&2
      printf 'Use: %s [--skip-iso]\n' "$0" >&2
      exit 1
      ;;
  esac
done

if ! command -v nix >/dev/null 2>&1; then
  printf '❌ Nix não encontrado no PATH.\n' >&2
  exit 1
fi

TOTAL=0
FAILURES=0

eval_host() {
  local kind="$1"
  local name="$2"
  local attr="$3"

  if [ "$SKIP_ISO" -eq 1 ] && [[ "$name" == iso-* ]]; then
    return 0
  fi

  TOTAL=$((TOTAL + 1))
  local start end output
  start="$(date +%s)"
  if output="$(nix eval --raw "$attr" 2>&1)"; then
    end="$(date +%s)"
    printf '✅ %-13s %-28s %ss\n' "$kind" "$name" "$((end - start))"
  else
    end="$(date +%s)"
    FAILURES=$((FAILURES + 1))
    printf '❌ %-13s %-28s %ss\n' "$kind" "$name" "$((end - start))"
    printf '%s\n' "$output" | sed -n '1,12p' | sed 's/^/   /'
  fi
}

printf '🔎 Auditando configurações do flake...\n\n'

mapfile -t HM_HOSTS < <(
  nix eval --raw .#homeConfigurations \
    --apply 'x: builtins.concatStringsSep "\n" (builtins.attrNames x)'
)
for host in "${HM_HOSTS[@]}"; do
  [ -z "$host" ] && continue
  eval_host "Home Manager" "$host" ".#homeConfigurations.\"$host\".activationPackage.drvPath"
done

mapfile -t NIXOS_HOSTS < <(
  nix eval --raw .#nixosConfigurations \
    --apply 'x: builtins.concatStringsSep "\n" (builtins.attrNames x)'
)
for host in "${NIXOS_HOSTS[@]}"; do
  [ -z "$host" ] && continue
  if [[ "$host" == iso-* ]]; then
    # ISOs precisam ser avaliadas pela imagem, não pelo toplevel.
    eval_host "NixOS (ISO)" "$host" ".#nixosConfigurations.\"$host\".config.system.build.isoImage.drvPath"
  else
    eval_host "NixOS" "$host" ".#nixosConfigurations.\"$host\".config.system.build.toplevel.drvPath"
  fi
done

printf '\n'
if [ "$FAILURES" -gt 0 ]; then
  printf '❌ %s de %s configuração(ões) falharam na avaliação.\n' "$FAILURES" "$TOTAL"
  exit 1
fi
printf '✅ %s configuração(ões) avaliadas sem erros.\n' "$TOTAL"
