#!/usr/bin/env bash
# shellcheck disable=SC2059
# polybar-bluetooth.sh — status do Bluetooth para a Polybar.
#
# Fala direto com o BlueZ via D-Bus (busctl). O `bluetoothctl` levava ~1 s por
# processo ("Waiting to connect to bluetoothd...") e este script era chamado a
# cada 3 s, queimando quase um núcleo inteiro de CPU o tempo todo. Com `busctl`
# cada consulta custa poucos milissegundos.

if ! command -v busctl >/dev/null 2>&1; then
  echo "%{F${COLOR_SURFACE2:-}}󰂲%{F-}"
  exit 0
fi

BLUEZ="org.bluez"

prop() { # path interface property
  busctl --system get-property "$BLUEZ" "$1" "$2" "$3" 2>/dev/null
}

prop_str() { # path interface property -> valor sem aspas
  prop "$1" "$2" "$3" | sed -e 's/^[a-z] //' -e 's/^"//' -e 's/"$//'
}

prop_bool() { # path interface property -> true/false
  prop "$1" "$2" "$3" | awk '{print $2}'
}

adapter_path() {
  busctl --system tree "$BLUEZ" 2>/dev/null | grep -oE '/org/bluez/hci[0-9]+' | head -n1
}

device_paths() { # caminhos /org/bluez/hciN/dev_XX_...
  busctl --system tree "$BLUEZ" 2>/dev/null \
    | grep -oE "/org/bluez/hci[0-9]+/dev_([0-9A-Fa-f]{2}_){5}[0-9A-Fa-f]{2}" \
    | sort -u
}

mac_from_path() {
  printf '%s' "$1" | sed -E 's#.*/dev_##; s/_/:/g' | tr '[:lower:]' '[:upper:]'
}

get_device_icon() {
  local icon_class="${1:-}"
  local uuids="${2:-}"
  local dev_name="${3:-}"
  local dev_name_lower="${dev_name,,}"

  # 1. Pelo atributo Icon do BlueZ
  case "$icon_class" in
    *audio-headphones*) echo "󰥰"; return ;;
    *audio-headset*)    echo "󰋋"; return ;;
    *audio-card*|*audio-speakers*) echo "󰓃"; return ;;
    *input-keyboard*)   echo "󰌌"; return ;;
    *input-mouse*)      echo "󰍽"; return ;;
    *input-gaming*)     echo "󰊴"; return ;;
    *phone*)            echo "󰏲"; return ;;
    *computer*)         echo "󰌢"; return ;;
    *wearable*|*watch*) echo "󰟾"; return ;;
  esac

  # 2. Pelas UUIDs anunciadas (perfis Bluetooth clássicos)
  if echo "$uuids" | grep -qiE '00001108|0000111e'; then
    echo "󰋋"; return
  elif echo "$uuids" | grep -qi '0000110b'; then
    echo "󰥰"; return
  elif echo "$uuids" | grep -qi '00001812'; then
    echo "󰍽"; return
  fi

  # 3. Pelo Nome do dispositivo (marcas e modelos populares)
  case "$dev_name_lower" in
    *mouse*|*trackball*|*"mx master"*|*mx-master*|*m590*|*m720*|*deathadder*|*g305*|*g502*|*g703*|*viper*)
      echo "󰍽"; return ;;
    *keyboard*|*teclado*|*"mx keys"*|*mx-keys*|*keychron*|*k380*|*k480*|*nuphy*|*anne*|*ducky*)
      echo "󰌌"; return ;;
    *headset*|*evolve*|*void*|*arctis*|*cloud*|*kraken*|*hs70*|*hs80*)
      echo "󰋋"; return ;;
    *headphone*|*fone*|*buds*|*airpod*|*freebud*|*soundcore*|*space*travel*|*moondrop*|*wh-*|*wf-*|*tune*|*live*|*earphone*)
      echo "󰥰"; return ;;
    *speaker*|*caixa*|*soundbar*|*jbl*|*echo*|*boombox*|*flip*|*charge*|*xtreme*|*wonderboom*)
      echo "󰓃"; return ;;
    *gamepad*|*controller*|*xbox*|*dualshock*|*dualsense*|*joy-con*|*8bitdo*)
      echo "󰊴"; return ;;
    *watch*|*miband*|*band*|*fitbit*|*garmin*)
      echo "󰟾"; return ;;
    *iphone*|*android*|*galaxy*|*pixel*|*celular*|*smartphone*|*xiaomi*|*redmi*)
      echo "󰏲"; return ;;
    *macbook*|*laptop*|*notebook*|*thinkpad*)
      echo "󰌢"; return ;;
  esac

  echo "󰂱"
}

format_batt() {
  local b="$1"
  [ -z "$b" ] && return
  local b_color="${COLOR_GREEN:-}"
  local b_icon="󰁹"
  if [ "$b" -le 20 ] 2>/dev/null; then
    b_color="${COLOR_RED:-}"
    b_icon="󰂃"
  elif [ "$b" -le 40 ] 2>/dev/null; then
    b_color="${COLOR_YELLOW:-}"
    b_icon="󰁼"
  elif [ "$b" -le 70 ] 2>/dev/null; then
    b_color="${COLOR_YELLOW:-}"
    b_icon="󰁾"
  fi
  echo "%{F$b_color}$b_icon $b%%{F-}"
}

battery_percent() { # path mac
  local path="$1" mac="$2" val=""
  val="$(prop_str "$path" "$BLUEZ.Battery1" Percentage)"
  if [ -z "$val" ]; then
    # Fallback para sysfs (/sys/class/power_supply)
    local mac_clean="${mac//:/_}"
    local mac_lower="${mac_clean,,}"
    local pdir
    for pdir in /sys/class/power_supply/*"$mac_clean"* /sys/class/power_supply/*"$mac_lower"*; do
      if [ -f "$pdir/capacity" ]; then
        val="$(cat "$pdir/capacity" 2>/dev/null || true)"
        [ -n "$val" ] && break
      fi
    done
  fi
  if ! [[ "$val" =~ ^[0-9]+$ ]] || [ "$val" -gt 100 ]; then
    val=""
  fi
  printf '%s' "$val"
}

ADAPTER="$(adapter_path)"
if [ -z "$ADAPTER" ]; then
  echo "%{F${COLOR_SURFACE2:-}}󰂲%{F-}"
  exit 0
fi

if [ "$(prop_bool "$ADAPTER" "$BLUEZ.Adapter1" Powered)" != "true" ]; then
  echo "%{F${COLOR_SURFACE2:-}}󰂲%{F-}"
  exit 0
fi

is_scanning=0
[ "$(prop_bool "$ADAPTER" "$BLUEZ.Adapter1" Discovering)" = "true" ] && is_scanning=1

conn_macs=()
conn_names=()
conn_icons=()
conn_batts=()

while IFS= read -r dpath; do
  [ -z "$dpath" ] && continue
  [ "$(prop_bool "$dpath" "$BLUEZ.Device1" Connected)" = "true" ] || continue

  mac="$(mac_from_path "$dpath")"
  name="$(prop_str "$dpath" "$BLUEZ.Device1" Alias)"
  [ -z "$name" ] && name="$(prop_str "$dpath" "$BLUEZ.Device1" Name)"
  [ -z "$name" ] && name="Dispositivo"

  icon_class="$(prop_str "$dpath" "$BLUEZ.Device1" Icon)"
  uuids="$(prop "$dpath" "$BLUEZ.Device1" UUIDs)"

  conn_macs+=("$mac")
  conn_names+=("$name")
  conn_icons+=("$(get_device_icon "$icon_class" "$uuids" "$name")")
  conn_batts+=("$(battery_percent "$dpath" "$mac")")
done < <(device_paths)

num_conn="${#conn_macs[@]}"
if [ "$num_conn" -eq 0 ]; then
  if [ "$is_scanning" -eq 1 ]; then
    echo "%{F${COLOR_BLUE:-}}󰑐 %{F${COLOR_TEXT:-}}Buscando...%{F-}"
  else
    echo "%{F${COLOR_SAPPHIRE:-}}󰂯%{F-}"
  fi
elif [ "$num_conn" -eq 1 ]; then
  icon="${conn_icons[0]}"
  name="${conn_names[0]}"
  short_name=$(echo "$name" | cut -c1-14)
  batt_str=$(format_batt "${conn_batts[0]}")
  scan_badge=""
  [ "$is_scanning" -eq 1 ] && scan_badge="%{F${COLOR_YELLOW:-}}󰑐 %{F-}"
  if [ -n "$batt_str" ]; then
    echo "$scan_badge%{F${COLOR_BLUE:-}}$icon%{F-} $short_name  $batt_str"
  else
    echo "$scan_badge%{F${COLOR_BLUE:-}}$icon%{F-} $short_name"
  fi
else
  icons_str=""
  main_idx=0
  for i in "${!conn_icons[@]}"; do
    ic="${conn_icons[$i]}"
    icons_str="$icons_str%{F${COLOR_BLUE:-}}$ic%{F-} "
    if [ "$ic" = "󰥰" ] || [ "$ic" = "󰋋" ] || [ "$ic" = "󰓃" ]; then
      main_idx=$i
    fi
  done
  main_name=$(echo "${conn_names[$main_idx]}" | cut -c1-12)
  batt_str=$(format_batt "${conn_batts[$main_idx]}")
  scan_badge=""
  [ "$is_scanning" -eq 1 ] && scan_badge="%{F${COLOR_YELLOW:-}}󰑐 %{F-}"
  if [ -n "$batt_str" ]; then
    echo "$scan_badge$icons_str$main_name  $batt_str"
  else
    echo "$scan_badge$icons_str$main_name"
  fi
fi
