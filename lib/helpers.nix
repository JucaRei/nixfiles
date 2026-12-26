# lib/helpers.nix — construtores de hosts (NixOS, Home Manager standalone e ISO).
{ inputs, outputs, ... }:

let
  lib = inputs.nixpkgs.lib.extend (
    self: _super: {
      my =
        (import ./options.nix { lib = self; })
        // (import ./import-dir.nix { lib = self; })
        // {
          apps = import ./apps.nix { lib = self; };
          disk = {
            btrfs = import ./disk/btrfs.nix;
          };
          theme = import ../modules/home-manager/desktop/theme/lib.nix { lib = self; };
        };
    }
  );

  defaults = {
    username = "juca";
    platform = "x86_64-linux";
  };

  # Plataformas suportadas. Darwin fica de fora para acelerar `nix flake check`.
  systems = [
    "x86_64-linux"
    "aarch64-linux"
  ];

  # Argumentos entregues a TODO módulo (NixOS e Home Manager).
  mkCommonArgs =
    {
      hostname,
      username,
      desktop,
      waylandShell,
      platform,
      stateVersion,
      isISO,
      isVM ? false,
    }:
    {
      inherit
        inputs
        outputs
        hostname
        username
        desktop
        waylandShell
        platform
        stateVersion
        isISO
        isVM
        ;
      isInstall = !isISO;
      isWorkstation = desktop != null;
      myLib = lib.my;
    };

  # nixgl.auto.nixGLDefault lê a NVIDIA do host (com --impure) e tenta construir um
  # nixGLNvidia que falha no nixpkgs 26.05. Com tipo explícito, fixa o default em
  # Intel/Mesa antes de qualquer módulo avaliá-lo.
  pinNixGLDefault = type: _final: prev: {
    nixgl = prev.nixgl // {
      auto = prev.nixgl.auto // {
        nixGLDefault = if type == "mesa" then prev.nixgl.nixGLMesa else prev.nixgl.nixGLIntel;
      };
    };
  };

  nixpkgsConfig = import ./nixpkgs-config.nix;

  # pkgs do Home Manager standalone (o nixpkgs.* do módulo HM não vale quando `pkgs` é passado).
  mkPkgs =
    { platform, nixGLType }:
    import inputs.nixpkgs {
      localSystem = platform;
      config = nixpkgsConfig;
      overlays = [
        inputs.nixgl.overlay
      ]
      ++ lib.optional (nixGLType != null && nixGLType != "auto") (pinNixGLDefault nixGLType)
      ++ [
        inputs.nur.overlays.default
      ]
      ++ builtins.attrValues outputs.overlays;
    };

  forAllSystems = lib.genAttrs systems;

  # Home Manager standalone (Debian, Fedora, etc.).
  #   hostname     carrega home-manager/hosts/<hostname>
  #   desktop      "bspwm" | "dwm" | "hyprland" | "mangowm" | "xfce4" | null (null = sem desktop)
  #   waylandShell "traditional" | "noctalia"
  #   useNixGL     envolve apps gráficos com nixGL (distros não-NixOS)
  #   nixGLType    "intel" | "mesa" | "auto" | "nvidia" | null (ver lib/nixgl/default.nix)
  mkHome =
    {
      hostname,
      username ? defaults.username,
      desktop ? null,
      waylandShell ? "traditional",
      platform ? defaults.platform,
      stateVersion ? "26.05",
      useNixGL ? true,
      nixGLType ? null,
      isISO ? false,
      isVM ? false,
    }:
    let
      pkgs = mkPkgs { inherit platform nixGLType; };
      nixGLWrapper = if useNixGL then (import ./nixgl { inherit pkgs nixGLType; }).wrapper else lib.id;
    in
    inputs.home-manager.lib.homeManagerConfiguration {
      inherit pkgs lib;
      extraSpecialArgs =
        mkCommonArgs {
          inherit
            hostname
            username
            desktop
            waylandShell
            platform
            stateVersion
            isISO
            isVM
            ;
        }
        // {
          isNixOS = false;
          inherit useNixGL nixGLType nixGLWrapper;
        };
      modules = [ ../home-manager ];
    };

  # NixOS completo, com Home Manager integrado.
  #   hostid  8 hex para ZFS/rede      isVM  máquina virtual
  #   isISO   por padrão, hostname com prefixo "iso-"
  mkNixos =
    {
      hostname,
      username ? defaults.username,
      desktop ? null,
      waylandShell ? "traditional",
      platform ? defaults.platform,
      hostid ? null,
      stateVersion ? "24.11",
      isISO ? lib.hasPrefix "iso-" hostname,
      isVM ? false,
    }:
    let
      commonArgs = mkCommonArgs {
        inherit
          hostname
          username
          desktop
          waylandShell
          platform
          stateVersion
          isISO
          isVM
          ;
      };
      installerModule =
        if desktop == null then "installation-cd-minimal.nix" else "installation-cd-graphical-base.nix";
    in
    lib.nixosSystem {
      specialArgs = commonArgs // {
        inherit hostid;
        notVM = !isVM;
      };
      modules = [
        ../nixos

        inputs.home-manager.nixosModules.home-manager
        {
          home-manager = {
            useGlobalPkgs = false;
            useUserPackages = true;
            backupFileExtension = "hm.backup";
            users.${username} = import ../home-manager;
            sharedModules = [
              (
                { osConfig, ... }:
                lib.mkIf (osConfig ? desktop) {
                  desktop = {
                    theme = {
                      name = lib.mkIf (osConfig.desktop.theme.name != null) (
                        lib.mkOverride 900 osConfig.desktop.theme.name
                      );
                      accent = lib.mkIf (osConfig.desktop.theme.accent != null) (
                        lib.mkOverride 900 osConfig.desktop.theme.accent
                      );
                    };
                    modifierKey = lib.mkIf (osConfig.desktop.modifierKey != null) (
                      lib.mkOverride 900 osConfig.desktop.modifierKey
                    );
                    wallpaper.directory = lib.mkIf (osConfig.desktop.wallpaper.directory != null) (
                      lib.mkOverride 900 osConfig.desktop.wallpaper.directory
                    );
                    monitors = lib.mkIf (osConfig.desktop.monitors != null) (
                      lib.mkOverride 900 osConfig.desktop.monitors
                    );
                  };
                }
              )
            ];
            extraSpecialArgs = commonArgs // {
              isNixOS = true;
              useNixGL = false;
              nixGLWrapper = lib.id;
              nixGLType = null;
            };
          };
        }
      ]
      ++ lib.optional isISO (inputs.nixpkgs + "/nixos/modules/installer/cd-dvd/${installerModule}");
    };

  # Imagem ISO (minimal ou gráfica).
  mkIso =
    {
      desktop ? null,
      platform ? defaults.platform,
      stateVersion ? "24.11",
    }:
    mkNixos {
      hostname = if desktop != null then "iso-${desktop}" else "iso-console";
      username = "nixos";
      isISO = true;
      inherit desktop platform stateVersion;
    };

  # Constrói todas as configurações a partir de um hosts.nix declarativo
  mkHosts =
    hostsFile:
    let
      spec = import hostsFile;
      inherit (defaults) username;

      homeConfigurations = lib.mapAttrs' (
        name: args:
        lib.nameValuePair "${username}@${name}" (
          mkHome (
            {
              inherit username;
            }
            // args
            // {
              hostname = name;
            }
          )
        )
      ) (spec.home or { });

      nixosConfigurations =
        lib.mapAttrs (
          name: args:
          mkNixos (
            {
              inherit username;
            }
            // args
            // {
              hostname = name;
            }
          )
        ) (spec.nixos or { })
        // lib.listToAttrs (
          map (
            desktop:
            let
              name = if desktop != null then "iso-${desktop}" else "iso-console";
            in
            lib.nameValuePair name (mkIso {
              inherit desktop;
            })
          ) (spec.isos or [ ])
        );
    in
    {
      inherit homeConfigurations nixosConfigurations;
    };

  # `nix flake check`: o flake check nativo já avalia todas as nixosConfigurations.
  # Adicionamos em `checks` as homeConfigurations standalone para validação completa,
  # além de verificações de qualidade contínua (fmt e shellcheck).
  mkChecks =
    { self, ... }:
    forAllSystems (
      system:
      let
        pkgs = inputs.nixpkgs.legacyPackages.${system};
        nixfmtPkg = pkgs.nixfmt;

        # drvPath sem contexto: força a avaliação mas não vira dependência de build.
        evalOnly =
          name: drv: pkgs.writeText "eval-${name}" (builtins.unsafeDiscardStringContext drv.drvPath);
        home = lib.mapAttrs' (
          name: cfg:
          lib.nameValuePair "home-${lib.replaceStrings [ "@" ] [ "-" ] name}" (
            evalOnly name cfg.activationPackage
          )
        ) self.homeConfigurations;

        qualityChecks = {
          fmt =
            pkgs.runCommand "check-fmt"
              {
                nativeBuildInputs = [ nixfmtPkg ];
              }
              ''
                find ${self} -name "*.nix" -not -path "*/.git/*" -exec ${lib.getExe nixfmtPkg} --check {} +
                touch $out
              '';

          shellcheck =
            pkgs.runCommand "check-shellcheck"
              {
                nativeBuildInputs = [ pkgs.shellcheck ];
              }
              ''
                find ${self} -name "*.sh" -not -path "*/.git/*" -exec shellcheck {} +
                touch $out
              '';

          settings =
            pkgs.runCommand "check-settings"
              {
                nativeBuildInputs = [
                  pkgs.bash
                  pkgs.gawk
                  pkgs.gnused
                  pkgs.gnugrep
                ];
              }
              ''
                ${pkgs.bash}/bin/bash ${self}/scripts/check-settings.sh ${self}
                touch $out
              '';

          attic-push = self.packages.${system}.attic-push-tests;

          nx-tests =
            pkgs.runCommand "check-nx"
              {
                nativeBuildInputs = [
                  pkgs.bash
                  pkgs.coreutils
                  pkgs.findutils
                  pkgs.gnutar
                  pkgs.gzip
                  pkgs.gawk
                  pkgs.gnused
                  pkgs.gnugrep
                  pkgs.nix
                ];
              }
              ''
                ${pkgs.bash}/bin/bash ${self}/scripts/tests/nx-smoke.sh ${self}
                touch $out
              '';
        };
      in
      # Todos os hosts atuais são x86_64; evita avaliar em aarch64.
      lib.optionalAttrs (system == defaults.platform) (home // qualityChecks)
    );
in
{
  inherit
    forAllSystems
    nixpkgsConfig
    mkHome
    mkNixos
    mkIso
    mkHosts
    mkChecks
    lib
    ;
  inherit (lib) my;
}
