# What it is: Cross-WM desktop utilities (audio output switcher, mic mute OSD, emoji picker).
# How to enable: Enabled automatically on workstations (`desktop.shared.desktopTools.enable = true`).
# Example: desktop.shared.desktopTools = { enable = true; emoji.enable = true; };
{
  config,
  lib,
  pkgs,
  isWorkstation ? true,
  ...
}:
let
  inherit (lib) mkIf optionals;
  cfg = config.desktop.shared.desktopTools;

  rofiAudioOutput = pkgs.writeShellApplication {
    name = "rofi-audio-output";
    runtimeInputs = [
      pkgs.pulseaudio
      pkgs.rofi
      pkgs.gawk
      pkgs.gnugrep
      pkgs.libnotify
    ];
    text = ''
      default_sink="$(pactl get-default-sink 2>/dev/null || true)"
      mapfile -t sinks < <(pactl list sinks | awk '
        /^\s*Name:/ { name=$2 }
        /^\s*Description:/ {
          sub(/^\s*Description:\s*/, "")
          print name "\t" $0
        }
      ')

      if [ "''${#sinks[@]}" -eq 0 ]; then
        notify-send -u low -i audio-speakers "Áudio" "Nenhuma saída de áudio encontrada."
        exit 0
      fi

      menu=""
      for entry in "''${sinks[@]}"; do
        name="''${entry%%	*}"
        desc="''${entry#*	}"
        if [ "$name" = "$default_sink" ]; then
          menu+="● $desc"$'\n'
        else
          menu+="  $desc"$'\n'
        fi
      done

      chosen="$(printf '%s' "$menu" | rofi -dmenu -i -p " 󰕾 Saída de Áudio " || true)"
      [ -z "$chosen" ] && exit 0
      chosen="''${chosen#● }"
      chosen="''${chosen#  }"

      for entry in "''${sinks[@]}"; do
        name="''${entry%%	*}"
        desc="''${entry#*	}"
        if [ "$desc" = "$chosen" ]; then
          pactl set-default-sink "$name"
          while IFS= read -r input_id; do
            [ -n "$input_id" ] && pactl move-sink-input "$input_id" "$name" 2>/dev/null || true
          done < <(pactl list short sink-inputs | awk '{print $1}')
          notify-send -u low -i audio-speakers -t 2000 "Saída de Áudio" "$desc"
          break
        fi
      done
    '';
  };

  desktopMicToggle = pkgs.writeShellApplication {
    name = "desktop-mic-toggle";
    runtimeInputs = [
      pkgs.pamixer
      pkgs.libnotify
    ];
    text = ''
      pamixer --default-source -t
      if [ "$(pamixer --default-source --get-mute)" = "true" ]; then
        notify-send -a "OSD" -u low -i microphone-sensitivity-muted -t 1500 "Microfone: Mutado"
      else
        vol="$(pamixer --default-source --get-volume)"
        notify-send -a "OSD" -u low -i microphone-sensitivity-high -h "int:value:$vol" -t 1500 "Microfone: Ativo ($vol%)"
      fi
    '';
  };
in
{
  options.desktop.shared.desktopTools = {
    enable = lib.my.mkBool isWorkstation "Habilitar utilitários de desktop completos (seletor de saída de áudio, OSD de microfone e seletor de emojis).";

    audioSwitcher.enable = lib.my.mkBool true "Instalar rofi-audio-output e desktop-mic-toggle.";

    emoji.enable = lib.my.mkBool true "Instalar rofimoji para seleção rápida de emojis via Rofi.";
  };

  config = mkIf cfg.enable {
    home.packages =
      optionals cfg.audioSwitcher.enable [
        rofiAudioOutput
        desktopMicToggle
      ]
      ++ optionals cfg.emoji.enable [ pkgs.rofimoji ];
  };
}
