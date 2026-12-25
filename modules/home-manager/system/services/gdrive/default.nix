{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.system.services.gdrive;
  inherit (lib) mkIf;

  mountArgs = [
    "${cfg.remoteName}:"
    cfg.mountPoint
    "--vfs-cache-mode"
    cfg.vfsCacheMode
    "--vfs-cache-max-size"
    cfg.vfsCacheMaxSize
    "--dir-cache-time"
    "5m"
    "--poll-interval"
    "15s"
  ]
  ++ cfg.extraArgs;
in
{
  options.system.services.gdrive = {
    enable = lib.my.mkBool false "Monta o Google Drive como um disco local via rclone (FUSE) e serviço systemd do usuário.";

    remoteName = lib.my.mkStr "gdrive" "Nome do remote configurado no rclone.";

    mountPoint = lib.my.mkStr "${config.home.homeDirectory}/Drive" "Diretório local onde o Google Drive será montado.";

    vfsCacheMode = lib.my.mkEnum [
      "off"
      "minimal"
      "writes"
      "full"
    ] "writes" "Modo de cache VFS do rclone (writes é recomendado para uso como disco local).";

    vfsCacheMaxSize = lib.my.mkStr "5G" "Tamanho máximo do cache VFS em disco (ex.: 5G, 10G).";

    extraArgs = lib.my.mkListOf lib.types.str [ ] "Argumentos extras passados ao comando rclone mount.";
  };

  config = mkIf cfg.enable {
    home.packages = [ pkgs.rclone ];

    systemd.user.services.rclone-gdrive = {
      Unit = {
        Description = "Montagem do Google Drive via rclone (${cfg.remoteName})";
        After = [ "network-online.target" ];
        Wants = [ "network-online.target" ];
        ConditionPathExists = "${config.xdg.configHome}/rclone/rclone.conf";
      };

      Service = {
        Type = "simple";
        Environment = [
          "PATH=/run/wrappers/bin:/usr/bin:/bin:${
            lib.makeBinPath [
              pkgs.rclone
              pkgs.coreutils
            ]
          }"
        ];
        ExecStartPre = "${pkgs.coreutils}/bin/mkdir -p ${lib.escapeShellArg cfg.mountPoint}";
        ExecStart = "${pkgs.rclone}/bin/rclone mount ${lib.escapeShellArgs mountArgs}";
        ExecStop = "/bin/sh -c 'fusermount3 -u ${lib.escapeShellArg cfg.mountPoint} || fusermount -u ${lib.escapeShellArg cfg.mountPoint}'";
        Restart = "on-failure";
        RestartSec = "10s";
      };

      Install = {
        WantedBy = [ "default.target" ];
      };
    };
  };
}
