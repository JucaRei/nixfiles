#!/usr/bin/env bash
# nitro-tune.sh — ajustes de estabilidade do Debian no Acer Nitro 5.
#
# Diagnóstico que motivou este script (logs de 2026-12-01):
#   • o firmware do Intel Wireless-AC 9560 quebrou ("Microcode SW error detected",
#     "FW error in SYNC CMD STATISTICS_CMD") logo depois de uma rajada de falhas
#     de alocação de memória (kswapd0 + zram + "iwlwifi: Failed to alloc_pages");
#   • o Wi-Fi ficou morto até um reset automático do firmware (~18 min);
#   • zswap e zram estavam ativos ao mesmo tempo, comprimindo as mesmas páginas
#     duas vezes e gerando "Write-error on swap-device".
#
# O que este script ajusta:
#   1. iwlmvm power_scheme=1 e iwlwifi power_save=0  (firmware sempre acordado)
#   2. Wi-Fi power save desligado no NetworkManager e no TLP
#   3. zswap desativado (o zram já faz compressão)
#   4. memória livre mínima + earlyoom mais cedo (evita thrash/travamento)
#
# Uso:
#   ./scripts/nitro-tune.sh # mostra o que está diferente (sem root)
#   sudo ./scripts/nitro-tune.sh --apply # aplica os arquivos de configuração
#   sudo ./scripts/nitro-tune.sh --refresh # regenera initramfs + GRUB sem mudar arquivos
#
# Depois de --apply ou --refresh, reinicie para os parâmetros de boot valerem.
set -euo pipefail

# As ferramentas de boot (update-grub, dracut) ficam em /usr/sbin, que muitas
# vezes não está no PATH de sessões de usuário.
PATH="/usr/local/sbin:/usr/sbin:/sbin:$PATH"

MODPROBE_FILE="/etc/modprobe.d/iwlwifi-nitro.conf"
TLP_FILE="/etc/tlp.d/10-nitro-wifi.conf"
SYSCTL_FILE="/etc/sysctl.d/99-nitro-estabilidade.conf"
GRUB_FILE="/etc/default/grub.d/99-nitro.cfg"
EARLYOOM_FILE="/etc/default/earlyoom"

APPLY=0
REFRESH=0
FORCE=0
for arg in "$@"; do
  case "$arg" in
    --apply) APPLY=1 ;;
    --refresh) REFRESH=1 ;;
    --force) FORCE=1 ;;
    -h|--help)
      awk 'NR > 1 && /^set -euo pipefail/ { exit } NR > 1 { sub(/^# ?/, ""); print }' "$0"
      exit 0
      ;;
    *)
      printf 'Opção desconhecida: %s\n' "$arg" >&2
      printf 'Use: %s [--apply] [--refresh] [--force]\n' "$0" >&2
      exit 1
      ;;
  esac
done

info() { printf 'ℹ️  %s\n' "$*"; }
ok() { printf '✅ %s\n' "$*"; }
warn() { printf '⚠️  %s\n' "$*"; }
err() { printf '❌ %s\n' "$*" >&2; }
title() { printf '\n\033[1m%s\033[0m\n' "$*"; }

if [ "$(uname -s)" != "Linux" ]; then
  err "Este script é específico para Linux/Debian."
  exit 1
fi

HOST="$(hostname 2>/dev/null || echo desconhecido)"
if [ "$HOST" != "nitro" ] && [ "$FORCE" -eq 0 ]; then
  err "Este script foi feito para o host 'nitro' (host atual: '$HOST')."
  info "Se for mesmo isso, rode com --force."
  exit 1
fi

if [ "$APPLY" -eq 1 ] || [ "$REFRESH" -eq 1 ]; then
  if [ "$(id -u)" -ne 0 ]; then
    err "--apply e --refresh precisam de root."
    info "Rode: sudo $0 $([ "$REFRESH" -eq 1 ] && echo --refresh || echo --apply)"
    exit 1
  fi
fi

CHANGES=0
BACKUP_SUFFIX=".bak.$(date +%Y%m%d%H%M%S)"

# install_file <caminho> <conteúdo>: mostra o diff e (com --apply) grava com backup.
install_file() {
  local path="$1"
  local content="$2"
  local current=""

  [ -f "$path" ] && current="$(cat "$path")"

  if [ "$current" = "$content" ]; then
    ok "já está certo: $path"
    return 0
  fi

  CHANGES=$((CHANGES + 1))
  if [ "$APPLY" -eq 0 ]; then
    warn "mudaria: $path"
    if [ -n "$current" ]; then
      diff -u <(printf '%s\n' "$current") <(printf '%s\n' "$content") | sed 's/^/     /' || true
    else
      printf '%s\n' "$content" | sed 's/^/     + /'
    fi
    return 0
  fi

  if [ -f "$path" ]; then
    cp -a "$path" "$path$BACKUP_SUFFIX"
    info "backup: $path$BACKUP_SUFFIX"
  fi
  mkdir -p "$(dirname "$path")"
  printf '%s\n' "$content" >"$path"
  ok "gravado: $path"
}

# refresh_boot: regenera initramfs e GRUB com a ferramenta disponível na distro.
# Debian 12 usa update-initramfs; Debian 13 (trixie) usa dracut; Arch usa mkinitcpio.
refresh_boot() {
  local -a initramfs_cmd=()
  local -a grub_cmd=()

  if command -v update-initramfs >/dev/null 2>&1; then
    initramfs_cmd=(update-initramfs -u -k all)
  elif command -v dracut >/dev/null 2>&1; then
    if dracut --help 2>&1 | grep -q -- '--regenerate-all'; then
      initramfs_cmd=(dracut --force --regenerate-all)
    else
      initramfs_cmd=(dracut --force)
    fi
  elif command -v mkinitcpio >/dev/null 2>&1; then
    initramfs_cmd=(mkinitcpio -P)
  fi

  if command -v update-grub >/dev/null 2>&1; then
    grub_cmd=(update-grub)
  elif command -v grub-mkconfig >/dev/null 2>&1 && [ -d /boot/grub ]; then
    grub_cmd=(grub-mkconfig -o /boot/grub/grub.cfg)
  fi

  if [ "${#initramfs_cmd[@]}" -gt 0 ]; then
    info "Regenerando o initramfs (${initramfs_cmd[*]})..."
    if "${initramfs_cmd[@]}" >/dev/null; then
      ok "initramfs atualizado."
    else
      err "falhou: ${initramfs_cmd[*]}"
      return 1
    fi
  else
    warn "Nenhuma ferramenta de initramfs encontrada (update-initramfs, dracut, mkinitcpio)."
  fi

  if [ "${#grub_cmd[@]}" -gt 0 ]; then
    info "Regenerando o GRUB (${grub_cmd[*]})..."
    if "${grub_cmd[@]}" >/dev/null; then
      ok "GRUB atualizado."
    else
      err "falhou: ${grub_cmd[*]}"
      return 1
    fi
  else
    warn "update-grub/grub-mkconfig não encontrados; ajuste o bootloader à mão."
  fi

  # Partes que valem sem reiniciar.
  if [ -d /etc/sysctl.d ] && command -v sysctl >/dev/null 2>&1; then
    if sysctl --system >/dev/null 2>&1; then
      ok "sysctl recarregado."
    else
      warn "não consegui recarregar o sysctl."
    fi
  fi
  if systemctl is-enabled tlp >/dev/null 2>&1; then
    if systemctl restart tlp >/dev/null 2>&1; then
      ok "TLP reiniciado."
    else
      warn "não consegui reiniciar o TLP."
    fi
  fi
  if systemctl is-enabled earlyoom >/dev/null 2>&1; then
    if systemctl restart earlyoom >/dev/null 2>&1; then
      ok "earlyoom reiniciado."
    else
      warn "não consegui reiniciar o earlyoom."
    fi
  fi
}

# boot_stale: 0 quando o boot atual ainda não tem as configurações gravadas.
boot_stale() {
  if [ -f "$GRUB_FILE" ] && ! grep -qw 'zswap.enabled=0' /proc/cmdline; then
    return 0
  fi
  if [ -r /sys/module/iwlwifi/parameters/power_save ] \
    && [ "$(cat /sys/module/iwlwifi/parameters/power_save)" != "0" ]; then
    return 0
  fi
  return 1
}

title "1. Driver Wi-Fi (Intel 9560)"
install_file "$MODPROBE_FILE" '# Acer Nitro 5 — Intel Wireless-AC 9560
# power_scheme=1 mantém o firmware ativo e evita o crash "Microcode SW error"
# quando o sistema fica sob pressão de memória.
options iwlmvm power_scheme=1
options iwlwifi power_save=0'

title "2. Power save do Wi-Fi (TLP)"
install_file "$TLP_FILE" '# Não baixar o rádio Wi-Fi: o 9560 derruba a conexão ao dormir.
WIFI_PWR_ON_AC=0
WIFI_PWR_ON_BAT=0'

title "3. Memória (zswap desligado, reserva livre e earlyoom)"
install_file "$SYSCTL_FILE" '# Nitro 5 — estabilidade sob pressão de memória.
# O zram já comprime; o zswap comprimia as mesmas páginas de novo.
vm.swappiness = 180
vm.page-cluster = 0
vm.watermark_boost_factor = 0
vm.watermark_scale_factor = 125
vm.min_free_kbytes = 262144'

# shellcheck disable=SC2016
install_file "$GRUB_FILE" '# Desativa o zswap: o zram-generator já faz compressão.
GRUB_CMDLINE_LINUX_DEFAULT="$GRUB_CMDLINE_LINUX_DEFAULT zswap.enabled=0"'

# earlyoom: preserva os comentários do Debian e troca só a linha de argumentos.
EARLYOOM_ARGS_LINE='EARLYOOM_ARGS="-m 7 -s 5 -r 3600"'
current_args=""
[ -f "$EARLYOOM_FILE" ] && current_args="$(grep -E '^EARLYOOM_ARGS=' "$EARLYOOM_FILE" || true)"
if [ "$current_args" = "$EARLYOOM_ARGS_LINE" ]; then
  ok "já está certo: $EARLYOOM_FILE"
else
  CHANGES=$((CHANGES + 1))
  if [ "$APPLY" -eq 0 ]; then
    warn "mudaria: $EARLYOOM_FILE (${current_args:-sem EARLYOOM_ARGS} -> $EARLYOOM_ARGS_LINE)"
  else
    if [ -f "$EARLYOOM_FILE" ]; then
      cp -a "$EARLYOOM_FILE" "$EARLYOOM_FILE$BACKUP_SUFFIX"
      info "backup: $EARLYOOM_FILE$BACKUP_SUFFIX"
      tmp="$(mktemp)"
      awk -v line="$EARLYOOM_ARGS_LINE" '
        /^EARLYOOM_ARGS=/ { print line; found = 1; next }
        { print }
        END { if (!found) print line }
      ' "$EARLYOOM_FILE" >"$tmp"
      cat "$tmp" >"$EARLYOOM_FILE"
      rm -f "$tmp"
    else
      printf '%s\n' "$EARLYOOM_ARGS_LINE" >"$EARLYOOM_FILE"
    fi
    ok "gravado: $EARLYOOM_FILE"
  fi
fi

title "4. NetworkManager"
if ! command -v nmcli >/dev/null 2>&1; then
  warn "nmcli não encontrado; pule esta etapa."
else
  mapfile -t WIFI_CONNS < <(
    nmcli -t -f NAME,TYPE connection show 2>/dev/null \
      | awk -F: '$2 == "802-11-wireless" {print $1}'
  )
  if [ "${#WIFI_CONNS[@]}" -eq 0 ]; then
    warn "nenhuma conexão Wi-Fi encontrada no NetworkManager."
  fi
  for conn in "${WIFI_CONNS[@]}"; do
    current="$(nmcli -g 802-11-wireless.powersave connection show "$conn" 2>/dev/null || echo '?')"
    [ -z "$current" ] && current="default"
    # 2 e "disable" são a mesma coisa; o nmcli mostra o nome, não o número.
    case "${current,,}" in
      2|disable)
        ok "powersave já desligado: $conn"
        continue
        ;;
    esac
    CHANGES=$((CHANGES + 1))
    if [ "$APPLY" -eq 0 ]; then
      warn "mudaria: $conn (wifi.powersave $current -> 2/disable)"
    else
      nmcli connection modify "$conn" wifi.powersave 2
      ok "powersave desligado: $conn"
    fi
  done
  if [ "$APPLY" -eq 1 ]; then
    nmcli device reapply wlan0 >/dev/null 2>&1 || true
  fi
fi

title "Resumo"

if [ "$REFRESH" -eq 1 ]; then
  refresh_boot || exit 1
  exit 0
fi

if [ "$CHANGES" -gt 0 ] && [ "$APPLY" -eq 0 ]; then
  warn "$CHANGES ajuste(s) pendente(s)."
  info "Para aplicar: sudo $0 --apply"
  exit 1
fi

if [ "$CHANGES" -gt 0 ]; then
  ok "$CHANGES ajuste(s) aplicado(s)."
fi

if [ "$CHANGES" -eq 0 ] && ! boot_stale; then
  ok "Nada a fazer: as configurações já estão gravadas e ativas neste boot."
  exit 0
fi

if [ "$CHANGES" -eq 0 ]; then
  ok "Nada a fazer: as configurações já estão gravadas."
  if [ "$APPLY" -eq 0 ]; then
    warn "Mas este boot ainda está com as configurações antigas."
    info "Para regenerar initramfs/GRUB: sudo $0 --refresh"
    exit 1
  fi
  info "As configurações de boot ainda não foram regeneradas; atualizando agora."
fi

refresh_boot || exit 1

warn "Reinicie para valer (zswap e parâmetros do iwlwifi só mudam no boot)."
info "Depois do boot, confira com: ./scripts/nitro-tune.sh"
