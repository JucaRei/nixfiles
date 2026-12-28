{
  config,
  lib,
  pkgs,
  osConfig ? null,
  ...
}:
let
  inherit (lib)
    optionalString
    mkDefault
    mkIf
    mkMerge
    ;

  isNixOS = osConfig != null;

  # Em hosts standalone (Debian/Fedora), o NSS do sistema pode não ter
  # libnss_mdns4_minimal instalada. O GVfs resolve nomes .local pelo DNS-SD
  # (Avahi) e o backend SMB precisa do NSS para chegar ao IPv4 anunciado.
  # Injetar libnss_mdns apenas no LD_LIBRARY_PATH do gvfsd (e seus filhos)
  # mantém a resolução .local funcionando sem editar /etc/nsswitch.conf.
  gvfsdNssMdns = pkgs.writeShellApplication {
    name = "gvfsd-nss-mdns";
    text = ''
      export LD_LIBRARY_PATH="${pkgs.nssmdns}/lib''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
      exec ${pkgs.gvfs}/libexec/gvfsd "$@"
    '';
  };

  cfg = config.system.programs.file-manager;
  cfgNautilus = config.system.programs.file-manager.nautilus or { enable = false; };
  cfgThunar = config.system.programs.file-manager.thunar or { enable = false; };
  cfgNemo = config.system.programs.file-manager.nemo or { enable = false; };
  cfgPcmanfm = config.system.programs.file-manager.pcmanfm or { enable = false; };

  # Determina qual gerenciador de arquivos é o preferencial/ativo
  chosenFM =
    if cfg.default != "auto" then
      cfg.default
    else if (cfgThunar.enable or false) then
      "thunar"
    else if (cfgNautilus.enable or false) then
      "nautilus"
    else if (cfgNemo.enable or false) then
      "nemo"
    else if (cfgPcmanfm.enable or false) then
      "pcmanfm"
    else
      "auto";

  nautilusBin =
    if (cfgNautilus.useSystemPackage or false) || (cfgNautilus.useSystemPackages or false) then
      "nautilus"
    else
      "${cfgNautilus.package or pkgs.nautilus}/bin/nautilus";

  thunarBin =
    if (cfgThunar.enable or false) then
      "${cfgThunar.package or pkgs.thunar}/bin/thunar"
    else
      "${pkgs.thunar}/bin/thunar";

  nemoBin =
    if (cfgNemo.useSystemPackage or false) || (cfgNemo.useSystemPackages or false) then
      "nemo"
    else
      "${cfgNemo.package or pkgs.nemo-with-extensions}/bin/nemo";

  pcmanfmBin =
    if (cfgPcmanfm.useSystemPackage or false) || (cfgPcmanfm.useSystemPackages or false) then
      "pcmanfm"
    else
      "${cfgPcmanfm.package or pkgs.pcmanfm}/bin/pcmanfm";

  activeCommand =
    if chosenFM == "nautilus" then
      nautilusBin
    else if chosenFM == "nemo" then
      nemoBin
    else if chosenFM == "pcmanfm" then
      pcmanfmBin
    else if chosenFM == "thunar" then
      thunarBin
    else
      "file-manager";

  activeDesktopFile =
    if chosenFM == "nautilus" then
      "org.gnome.Nautilus.desktop"
    else if chosenFM == "nemo" then
      "nemo.desktop"
    else if chosenFM == "pcmanfm" then
      "pcmanfm.desktop"
    else if chosenFM == "thunar" then
      "thunar.desktop"
    else
      null;

  # Despachante agnóstico acessível via terminal ou atalhos ('file-manager')
  fileManagerDispatcher = pkgs.writeShellScriptBin "file-manager" ''
    # Agnostic File Manager Dispatcher
    TARGET="''${1:-$HOME}"

    ${optionalString (chosenFM == "nautilus") ''
      exec ${nautilusBin} "$TARGET" "''${@:2}"
    ''}
    ${optionalString (chosenFM == "nemo") ''
      exec ${nemoBin} "$TARGET" "''${@:2}"
    ''}
    ${optionalString (chosenFM == "pcmanfm") ''
      exec ${pcmanfmBin} "$TARGET" "''${@:2}"
    ''}
    ${optionalString (chosenFM == "thunar") ''
      exec ${thunarBin} "$TARGET" "''${@:2}"
    ''}

    # Detecção dinâmica caso o binário não seja estático
    if command -v nautilus >/dev/null 2>&1; then
      exec nautilus "$TARGET" "''${@:2}"
    elif command -v nemo >/dev/null 2>&1; then
      exec nemo "$TARGET" "''${@:2}"
    elif command -v pcmanfm >/dev/null 2>&1; then
      exec pcmanfm "$TARGET" "''${@:2}"
    elif command -v thunar >/dev/null 2>&1; then
      exec thunar "$TARGET" "''${@:2}"
    else
      exec xdg-open "$TARGET"
    fi
  '';
  anyFMEnabled =
    (cfgThunar.enable or false)
    || (cfgNautilus.enable or false)
    || (cfgNemo.enable or false)
    || (cfgPcmanfm.enable or false);
in
{
  imports = lib.my.importDir ./.;

  options.system.programs.file-manager = {
    default =
      lib.my.mkEnum
        [
          "auto"
          "thunar"
          "nautilus"
          "nemo"
          "pcmanfm"
        ]
        "auto"
        ''
          Gerenciador de arquivos preferido do sistema.
          Se 'auto', seleciona automaticamente entre nautilus, nemo, pcmanfm ou thunar conforme ativado.
        '';

    activeCommand = lib.my.mkStr activeCommand "Comando executável para invocar o gerenciador de arquivos ativo em atalhos de WM e scripts.";

    enableThumbnails = lib.my.mkBool true ''
      Habilitar serviço global de miniaturas (Tumbler / Freedesktop Thumbnailer) e geradores
      (ffmpegthumbnailer, webp, poppler, libgsf, freetype, shared-mime-info) para todos os gerenciadores de arquivos.
    '';
  };

  config = mkMerge [
    {
      # Disponibiliza o despachante agnóstico no PATH do usuário
      home.packages = [
        fileManagerDispatcher
      ];
    }
    (mkIf (activeDesktopFile != null) {
      xdg.mimeApps = {
        defaultApplications = {
          "inode/directory" = mkDefault activeDesktopFile;
        };
        associations.added = {
          "inode/directory" = activeDesktopFile;
        };
      };
    })
    (mkIf anyFMEnabled {
      home = {
        sessionVariables = {
          GIO_EXTRA_MODULES = "${pkgs.gvfs}/lib/gio/modules:/usr/lib/x86_64-linux-gnu/gio/modules:/usr/lib64/gio/modules:/usr/lib/gio/modules\${GIO_EXTRA_MODULES:+:$GIO_EXTRA_MODULES}";
        };

        # Modelos padrão para o menu "Criar Documento" / "Novo Documento"
        file = {
          ".local/share/templates/Documento de Texto.txt".text = "";
          ".local/share/templates/Arquivo Vazio".text = "";
          ".local/share/templates/Script Shell.sh".text = "#!/usr/bin/env bash\n\n";
          ".local/share/templates/Documento Markdown.md".text = "# Título\n\n";
        };
      };

      systemd.user = mkIf pkgs.stdenv.isLinux {
        # Bridge FUSE do GVfs (/run/user/<uid>/gvfs) e diretório de templates
        tmpfiles.rules = [
          "d %t/gvfs 0700 - - - -"
          "L+ %h/Templates - - - - .local/share/templates"
        ];

        services = {
          gvfs-daemon = mkIf (!isNixOS) {
            Unit = {
              Description = "Virtual filesystem service (GVfs com NSS mDNS)";
              PartOf = [ "graphical-session.target" ];
            };
            Service = {
              ExecStart = "${gvfsdNssMdns}/bin/gvfsd-nss-mdns";
              Type = "dbus";
              BusName = "org.gtk.vfs.Daemon";
              Slice = "session.slice";
            };
          };

          gvfs-fuse = {
            Unit = {
              Description = "Virtual filesystem service - GNOME FUSE daemon";
              After = [ "gvfs-daemon.service" ];
              PartOf = [ "default.target" ];
              StartLimitIntervalSec = 60;
              StartLimitBurst = 3;
            };
            Service = {
              Type = "simple";
              Environment = [
                "PATH=/run/wrappers/bin:/usr/bin:/bin:${pkgs.fuse3}/bin"
              ];
              ExecStartPre = "-/bin/sh -c 'fusermount3 -u -z %t/gvfs 2>/dev/null || fusermount -u -z %t/gvfs 2>/dev/null || /usr/bin/fusermount3 -u -z %t/gvfs 2>/dev/null || /usr/bin/fusermount -u -z %t/gvfs 2>/dev/null || true; mkdir -p %t/gvfs'";
              ExecStart = "${pkgs.gvfs}/libexec/gvfsd-fuse -f %t/gvfs";
              ExecStop = "-/bin/sh -c 'fusermount3 -u -z %t/gvfs 2>/dev/null || fusermount -u -z %t/gvfs 2>/dev/null || /usr/bin/fusermount3 -u -z %t/gvfs 2>/dev/null || /usr/bin/fusermount -u -z %t/gvfs 2>/dev/null || true'";
              Restart = "on-failure";
              RestartSec = 10;
            };
            Install = {
              WantedBy = [ "default.target" ];
            };
          };
        };
      };

      # Garante que a ativação D-Bus direta do gvfsd também use o wrapper com NSS mDNS
      xdg.dataFile = mkIf (!isNixOS) {
        "dbus-1/services/org.gtk.vfs.Daemon.service".text = ''
          [D-BUS Service]
          Name=org.gtk.vfs.Daemon
          Exec=${gvfsdNssMdns}/bin/gvfsd-nss-mdns
          SystemdService=gvfs-daemon.service
        '';
      };
    })
    (mkIf (cfg.enableThumbnails && anyFMEnabled) {
      # Serviço de usuário Systemd para o daemon de miniaturas do FreeDesktop (Tumbler)
      systemd.user.services.tumbler = mkIf pkgs.stdenv.isLinux {
        Unit = {
          Description = "Thumbnail generator service (Tumbler / FreeDesktop)";
          PartOf = [ "graphical-session.target" ];
        };
        Service = {
          Type = "dbus";
          BusName = "org.freedesktop.thumbnails.Thumbnailer1";
          ExecStart = "${pkgs.tumbler}/lib/tumbler-1/tumblerd";
          Restart = "on-failure";
          RestartSec = 3;
          Environment = [
            "GIO_EXTRA_MODULES=${pkgs.gvfs}/lib/gio/modules:/usr/lib/x86_64-linux-gnu/gio/modules:/usr/lib64/gio/modules:/usr/lib/gio/modules"
            "XDG_DATA_DIRS=${pkgs.tumbler}/share:${pkgs.shared-mime-info}/share:${pkgs.gdk-pixbuf}/share:/usr/local/share:/usr/share"
          ];
        };
        Install = {
          WantedBy = [
            "graphical-session.target"
            "default.target"
          ];
        };
      };

      # Arquivos de ativação D-Bus para o barramento de sessão do usuário (~/.local/share/dbus-1/services)
      xdg.dataFile = {
        "dbus-1/services/org.freedesktop.thumbnails.Thumbnailer1.service".text = ''
          [D-BUS Service]
          Name=org.freedesktop.thumbnails.Thumbnailer1
          Exec=${pkgs.tumbler}/lib/tumbler-1/tumblerd
        '';
        "dbus-1/services/org.freedesktop.thumbnails.Manager1.service".text = ''
          [D-BUS Service]
          Name=org.freedesktop.thumbnails.Manager1
          Exec=${pkgs.tumbler}/lib/tumbler-1/tumblerd
        '';
        "dbus-1/services/org.freedesktop.thumbnails.Cache1.service".text = ''
          [D-BUS Service]
          Name=org.freedesktop.thumbnails.Cache1
          Exec=${pkgs.tumbler}/lib/tumbler-1/tumblerd
        '';
        "dbus-1/services/org.xfce.Tumbler.Thumbnailer1.service".text = ''
          [D-BUS Service]
          Name=org.xfce.Tumbler.Thumbnailer1
          Exec=${pkgs.tumbler}/lib/tumbler-1/tumblerd
        '';
        "dbus-1/services/org.xfce.Tumbler.Manager1.service".text = ''
          [D-BUS Service]
          Name=org.xfce.Tumbler.Manager1
          Exec=${pkgs.tumbler}/lib/tumbler-1/tumblerd
        '';
        "dbus-1/services/org.xfce.Tumbler.Cache1.service".text = ''
          [D-BUS Service]
          Name=org.xfce.Tumbler.Cache1
          Exec=${pkgs.tumbler}/lib/tumbler-1/tumblerd
        '';
      };

      # Limpa miniaturas marcadas como erro e reinicia o serviço Tumbler para todos os gerenciadores
      home.activation.cleanThumbnailFailCache = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        $DRY_RUN_CMD rm -rf "$HOME/.cache/thumbnails/fail" 2>/dev/null || true
        if systemctl --user is-active --quiet tumbler.service 2>/dev/null; then
          $DRY_RUN_CMD systemctl --user restart tumbler.service 2>/dev/null || true
        fi
      '';

      # Pacotes essenciais de thumbnailing compartilhados por todos os file managers
      home.packages = with pkgs; [
        tumbler
        ffmpegthumbnailer
        webp-pixbuf-loader
        libgsf
        poppler
        freetype
        shared-mime-info
      ];
    })
  ];
}
