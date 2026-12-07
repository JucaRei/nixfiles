{
  config,
  lib,
  pkgs,
  inputs,
  outputs,
  username,
  osConfig ? null,
  isWorkstation,
  stateVersion,
  ...
}:
let
  inherit (pkgs.stdenv) isLinux;
  inherit (lib)
    mapAttrsToList
    mkDefault
    mkIf
    optionals
    ;

  isNixOS = osConfig != null;
in
{
  imports = [
    ./attic-push.nix
    ./system
    ./desktop/theme
    ./desktop/environments
  ];
  config = {
    system.programs.editors.gedit.enable = isWorkstation;

    home = {
      inherit username;
      inherit stateVersion;

      packages =
        optionals (!isNixOS) [
          config.nix.package
        ]
        ++ optionals isWorkstation [
          pkgs.xdg-utils
        ];

      activation = {
        diff = lib.hm.dag.entryAnywhere ''
          if [[ -n ''${oldGenPath:-} ]] && [[ -n ''${newGenPath:-} ]]; then
            ${lib.getExe config.nix.package} \
              --extra-experimental-features 'nix-command' \
              store diff-closures $oldGenPath $newGenPath || true
          fi
        '';
      };

      enableNixpkgsReleaseCheck = false;

      sessionVariables = {
        NIXPKGS_ALLOW_UNFREE = "1";
      };
    };

    news.display = "silent";

    nixpkgs = {
      overlays = [
        inputs.nixgl.overlay
        inputs.nur.overlays.default
      ]
      ++ (builtins.attrValues outputs.overlays);

      config = import ../../lib/nixpkgs-config.nix;
    };

    nix =
      let
        flakeInputs = lib.filterAttrs (_: lib.isType "flake") inputs;
      in
      {
        # Opção A: Usar Lix ao invés do C++ Nix
        # package = mkIf (!isNixOS) (mkDefault pkgs.nixVersions.latest);
        package = mkIf (!isNixOS) (mkDefault pkgs.lix);

        settings = {
          experimental-features = "flakes nix-command";

          trusted-users = [
            "${username}"
            "@wheel"
          ];

          substituters = [
            "https://cache.nixos.org/"
            "https://nix-community.cachix.org"
            "http://attic.home.lan/homelab"
            "https://attic.jucalab.duckdns.org/homelab"
          ];

          trusted-public-keys = [
            "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
            "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
            "homelab:j4Isq2m7uXSwLr0hZon1uFg7yml10VDXsyEsji735H0="
          ];

          netrc-file = "/home/juca/.config/nix/netrc";

          warn-dirty = false;
          auto-optimise-store = true;
          connect-timeout = 3;
          fallback = true;
        };

        nixPath = mkIf (!isNixOS) (mapAttrsToList (n: _: "${n}=flake:${n}") flakeInputs);
      };

    systemd = {
      user = {
        startServices = mkIf isLinux "sd-switch"; # Nicely reload system units when changing configs
      };
    };
  };
}
