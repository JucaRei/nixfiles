{
  config,
  lib,
  pkgs,
  inputs,
  username,
  isNixOS ? false,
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

          inherit (lib.my.nixSettings) substituters trusted-public-keys;
          inherit (lib.my.nixSettings.common)
            warn-dirty
            auto-optimise-store
            connect-timeout
            fallback
            ;

          netrc-file = "${config.home.homeDirectory}/.config/nix/netrc";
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
