# Advanced host-specific configurations for nitro
{
  pkgs,
  config,
  lib,
  ...
}:
{
  config = {
    desktop.bspwm.extraKeybindings = {
      "ctrl + shift + t" = "bspc node -t '~floating'";
    };

    system = {
      programs = {
        multimedia.mpv = {
          profile = "nitro";
          hybridGraphics = true;
          vaapiDevice = "/dev/dri/by-path/pci-0000:00:02.0-render";
          defaultNvidia = true;
        };

        editors = {
          antigravity.enable = true;
          vscode = {
            enable = false;
            enableConfigurableSettings = false;
          };
        };

        browsers = {
          chromium = {
            enable = true;
            version = "brave-origin";
          };
        };
      };

      services = {
        flatpak = {
          enable = true;
          packages = [
            (
              let
                sha256 = "b0df008a450c061b2a92dd96087b7827792c08d5d015e6cf47b73eebb737482e";
              in
              {
                appId = "io.github.karem505.whatRust";
                inherit sha256;
                bundle = "${pkgs.fetchurl {
                  url = "https://github.com/karem505/whatRust/releases/download/v0.6.16/whatRust_x86_64.flatpak";
                  inherit sha256;
                }}";
              }
            )
            "com.mikrotik.WinBox"
          ];
          overrides = {
            "io.github.karem505.whatRust" = {
              Environment = {
                WEBKIT_DISABLE_DMABUF_RENDERER = "1";
              };
            };
          };
        };
        gdrive = {
          enable = true;
          remoteName = "googledrive";
          mountPoint = "${config.home.homeDirectory}/gdrive";
        };
      };
    };

    home = {
      packages = [
        (pkgs.writeShellScriptBin "vainfo-intel" ''
          if [ -n "$DISPLAY" ] || [ -n "$WAYLAND_DISPLAY" ]; then
            exec vainfo "$@"
          else
            intel_render="$(ls /dev/dri/by-path/*00:02.0-render 2>/dev/null || echo /dev/dri/renderD129)"
            exec vainfo --display drm --device "$intel_render" "$@"
          fi
        '')
      ]
      ++ lib.optionals config.system.programs.multimedia.mpv.enable [
        (pkgs.writeShellScriptBin "mpv-nvidia" ''
          if [ -x "$HOME/.nix-profile/bin/mpv" ]; then
            mpv_bin="$HOME/.nix-profile/bin/mpv"
            for nv_dir in /usr/lib/x86_64-linux-gnu/nvidia/current /usr/lib64/nvidia; do
              if [ -d "$nv_dir" ]; then
                export LD_LIBRARY_PATH="$nv_dir''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
              fi
            done
          elif [ -x /usr/bin/mpv ]; then
            unset LD_LIBRARY_PATH
            unset LIBVA_DRIVERS_PATH
            unset LIBVA_DRIVER_NAME
            unset LIBGL_DRIVERS_PATH
            unset GBM_BACKENDS_PATH
            unset __EGL_VENDOR_LIBRARY_FILENAMES
            mpv_bin="/usr/bin/mpv"
          else
            echo "mpv-nvidia: nenhum binário do mpv (Nix ou /usr/bin/mpv) encontrado!" >&2
            exit 1
          fi

          exec env __NV_PRIME_RENDER_OFFLOAD=1 \
                   __VK_LAYER_NV_optimus=NVIDIA_only \
                   "$mpv_bin" --profile=nvidia "$@"
        '')
      ];

      shellAliases = {
        vainfo = "vainfo-intel";
      };

      sessionPath = [
        "/usr/sbin"
        "/sbin"
      ];

      sessionVariables = {
        AI_MEMORY_DATA_DIR = "${config.home.homeDirectory}/.local/share/akita-ai-memory";
        AI_MEMORY_SERVER_URL = "http://127.0.0.1:49375";
        NIX_REMOTE = "daemon";
        LC_ALL = "";
        LIBVA_DRIVER_NAME = "iHD";
        LIBVA_DRIVERS_PATH = "/usr/lib/x86_64-linux-gnu/dri:${pkgs.intel-media-driver}/lib/dri";
      };
    };

    programs.antigravity-cli.enable = true;

    services.polybar.config."module/keyboard" = {
      layout-icon-0 = "us;INTL";
      layout-icon-1 = "br;ABNT2";
      label-layout = "%icon%";
    };

    # ai-memory (Akita on Rails): porta 49375 no host porque o serviço de
    # background do OpenCode Desktop ocupa 127.0.0.1:49374. Gerenciado como
    # serviço systemd próprio (e não via services.podman.containers/Quadlet),
    # pois o Quadlet usa --rm e ExecStop=podman rm, removendo o container ao
    # parar; aqui o container permanece em podman ps -a e podman start funciona.
    systemd.user.services.podman-ai-memory = {
      Unit = {
        Description = "ai-memory (Akita on Rails) - memória de longo prazo para agentes de IA";
      };
      Service = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = lib.escapeShellArgs [
          "${config.system.services.podman.package}/bin/podman"
          "run"
          "--name"
          "ai-memory"
          "--replace"
          "--detach"
          "--restart=unless-stopped"
          "--userns=keep-id"
          "--publish"
          "127.0.0.1:49375:49374"
          "--volume"
          "${config.home.homeDirectory}/.local/share/akita-ai-memory:/data:Z"
          "--env"
          "AI_MEMORY_BIND=0.0.0.0:49374"
          "--env"
          "AI_MEMORY_DATA_DIR=/data"
          "--env"
          "AI_MEMORY_ALLOWED_HOSTS=localhost,127.0.0.1,::1,host.containers.internal"
          "--label"
          "io.containers.autoupdate=registry"
          "docker.io/akitaonrails/ai-memory:latest"
        ];
        ExecStop = "-${config.system.services.podman.package}/bin/podman stop --time 30 ai-memory";
      };
      Install = {
        WantedBy = [ "default.target" ];
      };
    };

    # Desativado temporariamente (junto com `# "solaar"` em apps.nix)
    # systemd.user.services.solaar = {
    #   Unit = {
    #     Description = "Solaar (Logitech Device Manager)";
    #     PartOf = [ "graphical-session.target" ];
    #     After = [ "graphical-session.target" ];
    #   };
    #   Service = {
    #     ExecStart = "${pkgs.solaar}/bin/solaar --window=hide";
    #     Restart = "on-failure";
    #     RestartSec = 3;
    #     PassEnvironment = [
    #       "DISPLAY"
    #       "XAUTHORITY"
    #     ];
    #   };
    #   Install = {
    #     WantedBy = [ "graphical-session.target" ];
    #   };
    # };
  };
}
