# Noctalia (v5+): usa versão mais recente do unstable (com fallback stable) + wrapper com xdg-utils e auto-patch do plugin keymap
final: prev:
let
  baseNoctalia = final.unstable.noctalia or prev.noctalia;
  keymapPatch = ./patches/noctalia-keymap-performance.patch;
in
final.symlinkJoin {
  name = "noctalia-${baseNoctalia.version or "5.0.0"}";
  paths = [ baseNoctalia ];
  postBuild = ''
        rm "$out/bin/noctalia"
        cat > "$out/bin/noctalia" << EOF
    #!${final.bash}/bin/bash
    export PATH="${
      final.lib.makeBinPath [
        final.xdg-utils
        final.patch
      ]
    }:\$PATH"

    KEYMAP_PANEL="\$HOME/.local/state/noctalia/plugins/materialized/community/keymap/panel.luau"
    if [ -f "\$KEYMAP_PANEL" ] && ! grep -q "PANEL_STEP_KEY" "\$KEYMAP_PANEL" 2>/dev/null; then
      ${final.patch}/bin/patch -s -f "\$KEYMAP_PANEL" < "${keymapPatch}" 2>/dev/null || true
    fi

    exec "${baseNoctalia}/bin/noctalia" "\$@"
    EOF
        chmod +x "$out/bin/noctalia"
  '';
  passthru = (baseNoctalia.passthru or { }) // {
    unwrapped = baseNoctalia;
    inherit keymapPatch;
  };
}
