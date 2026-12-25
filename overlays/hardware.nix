# Fix for nvidia_x11_legacy340 on modern nixpkgs KBuild (Issue #554929 / PR #555840)
# Permite compilação dos módulos de kernel quando $src aponta para o store read-only do Nix.
_final: prev:
prev.linuxKernel
// {
  packagesFor =
    kernel:
    (prev.linuxKernel.packagesFor kernel).extend (
      _lFinal: lPrev: {
        nvidia_x11_legacy340 = lPrev.nvidia_x11_legacy340.overrideAttrs (old: {
          patches = (old.patches or [ ]) ++ [
            ./patches/legacy340-for-nix-kernel-modules.patch
          ];
          postFixup = (old.postFixup or "") + ''
            if [ -d "$bin/lib/xorg/modules/extensions" ]; then
              ln -sf libglx.so.340.108 "$bin/lib/xorg/modules/extensions/libglx.so"
            fi
          '';
        });
      }
    );
}
