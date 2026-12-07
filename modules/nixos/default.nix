{
  config,
  inputs,
  outputs,
  pkgs,
  platform,
  lib,
  isInstall,
  stateVersion,
  username,
  ...
}:
let
  inherit (lib) mkDefault mkOptionDefault mkIf;
in
{
  imports = lib.my.importDir ./.;

  config = {
    nix =
      let
        flakeInputs = lib.filterAttrs (_: lib.isType "flake") inputs;
      in
      {
        # Opção A: Usar Lix ao invés do C++ Nix
        package = pkgs.lix;

        # give nix-daemon the lowest priority
        daemonIOSchedClass = "idle";
        daemonCPUSchedPolicy = "idle";
        daemonIOSchedPriority = 7;
        settings = {
          # accept-flake-config = true;
          # extra-sandbox-paths = [ "/bin/sh=${pkgs.bash}/bin/sh" ];
          experimental-features = [
            "nix-command" # Enable the new 'nix' command
            "flakes" # Enable flakes
            "auto-allocate-uids" # allow nix to automatically pick UIDs, rather than creating nixbld* user accounts
            # "pipe-operators" # C++ Nix >= 2.22 only (não suportado pelo Lix)
            # "ca-derivations" # Depreciado/não suportado pelo Lix
            # "repl-flake" # repl to inspect a flake
            # "recursive-nix" # let nix invoke itself
            # "configurable-impure-env" # allow impure environments
            # "git-hashing" # allow store objects which are hashed via Git's hashing algorithm
            # "verified-fetches" # enable verification of git commit signatures for fetchGit
            # "cgroups" # allow nix to execute builds inside cgroups
          ];
          system-features = [
            # "gccarch-x86-64-v3" # Allows building v3 packages
            # "gccarch-x86-64-v4" # Allows building v4 packages
            "kvm" # Virtualization support
            "big-parallel" # High-parallelism builds
            "benchmark" # Performance-sensitive builds
            "nixos-test" # NixOS testing
            "uid-range" # For auto-allocate-uids
            # "recursive-nix"
          ];
          substituters = [
            "https://nix-community.cachix.org"
            "https://cache.nixos.org"
            "http://attic.home.lan/homelab"
            "https://attic.jucalab.duckdns.org/homelab"
          ];
          trusted-public-keys = [
            "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs=" # nix-community cachix
            "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY=" # NixOS cache
            "homelab:j4Isq2m7uXSwLr0hZon1uFg7yml10VDXsyEsji735H0=" # Attic self-hosted
            # Add more if needed for other caches
          ];
          ### Avoid unwanted garbage collection when using nix-direnv
          keep-outputs = true;
          keep-derivations = true;
          keep-going = false;
          warn-dirty = false;
          tarball-ttl = 300; # Set the time-to-live (in seconds) for cached tarballs to 300 seconds (5 minutes)
          flake-registry = ""; # Opinionated: disable global registry
          nix-path = mkOptionDefault config.nix.nixPath; # Workaround for https://github.com/NixOS/nix/issues/9574
          trusted-users = [
            "root"
            "${username}"
          ];
          # Auto-optimize store to reduce disk usage
          auto-optimise-store = true;
          # Build parallelism
          max-jobs = mkDefault "auto";
          # Free up space automatically
          min-free = 2048 * 1024 * 1024; # 2GiB
          max-free = 4096 * 1024 * 1024; # 4GiB
          log-lines = 25;
          connect-timeout = 3;
          fallback = true;
        };
        channel.enable = false; # Opinionated: disable channels
        # Opinionated: make flake registry and nix path match flake inputs
        registry = lib.mapAttrs (_: flake: { inherit flake; }) flakeInputs;
        nixPath = lib.mapAttrsToList (n: _: "${n}=flake:${n}") flakeInputs;
      };

    programs = {
      zsh.enable = true;
    };

    nixpkgs = {
      overlays = builtins.attrValues outputs.overlays;
      config = import ../../lib/nixpkgs-config.nix;
      hostPlatform = mkDefault "${platform}";
    };

    system = {
      nixos.label = mkIf isInstall "NIXOS_SYSTEM";
      inherit stateVersion;

      activationScripts = {
        diff = {
          supportsDryActivation = true;
          text = ''
            BLUE=$(${pkgs.ncurses}/bin/tput setaf 4 2>/dev/null || true)
            CLEAR=$(${pkgs.ncurses}/bin/tput sgr0 2>/dev/null || true)
            if [[ -e /run/current-system ]]; then
              echo "$BLUE   $CLEAR System Diff Report $BLUE   $CLEAR"
              echo "#"
              mkdir -p /var/log/nix
              (${pkgs.nvd}/bin/nvd --color=always --nix-bin-dir=${config.nix.package}/bin diff "$(${pkgs.uutils-coreutils-noprefix}/bin/readlink "/run/current-system")" "$systemConfig" | tee /var/log/nix/nix-changelog) || true
              echo "#"
              echo "$BLUE                $CLEAR"
            fi
          '';
        };

        nixos-needsreboot = mkIf isInstall {
          supportsDryActivation = true;
          text = "${
            lib.getExe inputs.nixos-needsreboot.packages.${pkgs.stdenv.hostPlatform.system}.default
          } \"$systemConfig\" || true";
        };
      };
    };
  };
}
