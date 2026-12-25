{ inputs, ... }:
let
  nixpkgsConfig = import ../lib/nixpkgs-config.nix;

  mkChannel =
    final: input:
    import input {
      inherit (final.stdenv.hostPlatform) system;
      config =
        nixpkgsConfig
        // {
          permittedInsecurePackages = final.config.permittedInsecurePackages or [ ];
        }
        // final.lib.optionalAttrs (final.config ? allowInsecurePredicate) {
          # Repassa o predicado do host para os canais extras (unstable, older).
          # Sem isso, pacotes inseguros aceitos por predicado no host (ex.: broadcom-sta
          # do kernel do unstable no rocinante) continuam bloqueados na instância do canal.
          inherit (final.config) allowInsecurePredicate;
        };
    };
in
{
  # Pacotes customizados locais do diretório 'pkgs/'
  localPackages = final: _prev: import ../pkgs final;

  # Overrides e correções sobre pacotes do Nixpkgs
  modifiedPackages = final: prev: {
    makeModulesClosure = x: prev.makeModulesClosure (x // { allowMissing = true; });

    # Fallback para antigravity-cli do unstable caso ausente no stable
    antigravity-cli = (prev.antigravity-cli or final.unstable.antigravity-cli).overrideAttrs (_old: {
      doInstallCheck = false;
      installCheckPhase = "true";
    });

    # Polybar com suporte nativo a PulseAudio habilitado globalmente (necessário para internal/pulseaudio)
    polybar = prev.polybar.override {
      pulseSupport = true;
      i3Support = false;
    };

    profile-sync-daemon = import ./psd.nix final prev;
    noctalia = import ./noctalia.nix final prev;
    linuxKernel = import ./hardware.nix final prev;

    sf-mono-liga-bin = prev.stdenvNoCC.mkDerivation {
      pname = "sf-mono-liga-bin";
      version = "dev";
      src = inputs.sf-mono-liga-src;
      dontConfigure = true;
      dontBuild = true;
      installPhase = ''
        mkdir -p $out/share/fonts/opentype
        cp -R $src/*.otf $out/share/fonts/opentype/
      '';
    };

    # Fix for Vivaldi (8.x+): ensure update-ffmpeg is executable and opt/vivaldi is in LD_LIBRARY_PATH
    vivaldi = prev.vivaldi.overrideAttrs (old: {
      postInstall = (old.postInstall or "") + ''
        chmod +x "$out/opt/vivaldi/update-ffmpeg"
        wrapProgram "$out/bin/vivaldi" \
          --prefix LD_LIBRARY_PATH : "$out/opt/vivaldi"
      '';
    });

    # Fix for Catfish: requires which, findutils and file in PATH to detect search backend (locate/find)
    catfish = prev.catfish.overrideAttrs (old: {
      preFixup = (old.preFixup or "") + ''
        gappsWrapperArgs+=(--prefix PATH : "${
          final.lib.makeBinPath [
            final.which
            final.findutils
            final.file
          ]
        }")
      '';
    });
  };

  # Canais adicionais acessíveis via 'pkgs.unstable.<pkg>' e 'pkgs.older.<pkg>' (OpenSSH legado 22.11)
  unstablePackages = final: _prev: {
    unstable = mkChannel final inputs.nixpkgs-unstable;
  };

  olderPackages = final: _prev: {
    older = mkChannel final inputs.nixpkgs-older;
  };
}
