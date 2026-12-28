{
  config,
  lib,
  pkgs,
  osConfig ? null,
  nixGLWrapper ? lib.id,
  ...
}:
let
  inherit (lib) optionals mkIf;
  cfg = config.system.programs.browsers.chromium;

  isNixOS = osConfig != null;
  # Declarative check on NixOS (true if VA-API packages present)
  hasVaapi =
    if isNixOS then
      lib.any (pkg: lib.hasPrefix "vaapi" (pkg.name or "") || lib.hasPrefix "libva" (pkg.name or "")) (
        osConfig.hardware.graphics.extraPackages or (osConfig.hardware.opengl.extraPackages or [ ])
      )
    else
      false; # Fallback; runtime check below for non-NixOS
in
{
  options = {
    system.programs.browsers.chromium = {
      enable = lib.my.mkBool false "Enable's chrome web based browser.";
      version = lib.my.mkEnum [
        "chromium"
        "ungoogled-chromium"
        "google-chrome"
        "brave"
        "brave-origin"
        "vivaldi"
        "edge"
      ] "brave" "Choose which chromium version you want.";
    };
  };
  config = mkIf cfg.enable {
    home = {
      # Ensure Vivaldi proprietary codecs (H.264 / AAC) are fetched
      activation.setupVivaldiCodecs = lib.mkIf (cfg.version == "vivaldi") (
        lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          ${pkgs.bash}/bin/bash "${config.programs.chromium.package}/opt/vivaldi/update-ffmpeg" --user || true
        ''
      );
    };

    # Brave Origin: o HM não reconhece o pacote (pname do wrapper nixGL não está
    # em supportedBrowsers) e gravaria extensões/native-messaging em
    # ~/.config/chromium — pasta que o binário nunca lê e que o PSD transforma
    # em symlink para tmpfs (estado perdido a cada switch). Declarar os arquivos
    # direto no perfil real do Brave Origin.
    xdg.configFile = mkIf (cfg.version == "brave-origin") (
      let
        extJson = builtins.toJSON {
          external_update_url = "https://clients2.google.com/service/update2/crx";
        };
        nativeHostsJoined = pkgs.symlinkJoin {
          name = "brave-origin-native-messaging-hosts";
          paths = with pkgs; [
            bukubrow
            ff2mpv-rust
          ];
        };
      in
      {
        "BraveSoftware/Brave-Origin/External Extensions/cjpalhdlnbpafiamejdnhcphjbkeiagm.json".text =
          extJson;
        "BraveSoftware/Brave-Origin/External Extensions/ibplnjkanclpjokhdolnendpplpjiace.json".text =
          extJson;
        "BraveSoftware/Brave-Origin/External Extensions/hpcmeljpfhclmddogcblpfenipkdbdfh.json".text =
          extJson;
        "BraveSoftware/Brave-Origin/External Extensions/pbnndmlekkboofhnbonilimejonapojg.json".text =
          extJson;
        "BraveSoftware/Brave-Origin/NativeMessagingHosts" = {
          source = "${nativeHostsJoined}/etc/chromium/native-messaging-hosts";
          recursive = true;
        };
      }
    );

    programs.chromium = {
      enable = true;
      package =
        if cfg.version == "chromium" then
          nixGLWrapper pkgs.chromium
        else if cfg.version == "ungoogled-chromium" then
          nixGLWrapper pkgs.ungoogled-chromium
        else if cfg.version == "google-chrome" then
          nixGLWrapper pkgs.google-chrome
        # else if cfg.version == "opera" then
        #   (pkgs.opera.override { proprietaryCodecs = true; })
        else if cfg.version == "vivaldi" then
          nixGLWrapper pkgs.vivaldi
        # .override
        # {
        #   proprietaryCodecs = true;
        #   enableWidevine = false;
        #   # qt = "qt6";
        # }
        else if cfg.version == "edge" then
          nixGLWrapper pkgs.microsoft-edge
        else if cfg.version == "brave-origin" then
          nixGLWrapper pkgs.brave-origin
        else
          nixGLWrapper pkgs.brave;

      commandLineArgs = [
        "--no-default-browser-check"
        "--restore-last-session"

        # Force GPU accleration
        "--ignore-gpu-blocklist"
        # "--enable-zero-copy"
        # "--enable-unsafe-webgpu"

        # Reduce memory usage
        "--process-per-site"

        # Enable additional features
        "--enable-features=WebUIDarkMode"
        "--enable-features=WebRTCPipeWireCapturer"
      ]
      ++ optionals (config.desktop.display-servers.backend == "wayland") [
        # Force to run on Wayland
        "--ozone-platform-hint=auto"
        "--ozone-platform=wayland"
        "--enable-wayland-ime"
        "--enable-features=WaylandWindowDecorations"
        "--disable-features=Vulkan"
      ]
      ++ optionals hasVaapi [
        "--enable-features=VaapiVideoDecodeLinuxGL"
        "--enable-features=VaapiVideoDecoder"
      ];

      # No brave-origin estes arquivos vão para BraveSoftware/Brave-Origin
      # (ver xdg.configFile acima); aqui ficam vazios para o HM não escrever
      # em ~/.config/chromium.
      extensions = optionals (cfg.version != "brave-origin") [
        "cjpalhdlnbpafiamejdnhcphjbkeiagm" # uBlock Origin
        "ibplnjkanclpjokhdolnendpplpjiace" # simple translate
        "hpcmeljpfhclmddogcblpfenipkdbdfh" # Tokyo Night Storm
        "pbnndmlekkboofhnbonilimejonapojg" # Midnight Lizard
      ];

      nativeMessagingHosts = optionals (cfg.version != "brave-origin") (
        with pkgs;
        [
          bukubrow
          ff2mpv-rust
        ]
      );
    };
  };
}
