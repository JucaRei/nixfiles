{
  lib,
  pkgs,
  username,
  isISO ? false,
  ...
}:

let
  # Não ler `config.users.users.<name>.home`: `users.users` depende de
  # `nix.nrBuildUsers`, que depende de `nix.settings` (onde o hook é definido),
  # o que gera recursão infinita. O home padrão do usuário neste repo é fixo.
  home = "/home/${username}";
  stateDir = "${home}/.local/state/attic-push";

  # O daemon executa o hook como root; o wrapper reduz privilégios para o
  # usuário dono da fila (ver `pkgs/system/attic-push/hook-daemon.nix`).
  # O caminho no Nix Store é imutável e faz parte da geração do sistema.
  daemonHook = pkgs.attic-push-daemon-hook.override {
    user = username;
    inherit home stateDir;
  };
in
lib.mkIf (!isISO) {
  # Captura as saídas construídas localmente (não roda para substitutos).
  nix.settings.post-build-hook = "${daemonHook}/bin/attic-push-hook-daemon";

  # `sudo nixos-rebuild switch` executa o cliente como root, que não lê o
  # netrc do usuário e recebia `401` no pull (compilando tudo de novo).
  # Apontar o `netrc-file` de sistema para o mesmo arquivo resolve o caso sem
  # duplicar o token nem tornar a cache pública. Se o arquivo ainda não
  # existir, o Nix apenas segue sem credencial.
  nix.settings.netrc-file = "${home}/.config/nix/netrc";

  # A fila é processada pelo serviço de usuário do Home Manager
  # (`modules/home-manager/attic-push.nix`). O linger mantém o gerenciador de
  # usuário ativo para o worker drenar a fila mesmo sem login.
  users.users.${username}.linger = true;

  # Versões anteriores usavam estado root em /var/lib/attic-push. Remover
  # libera as GC roots órfãs que impediam a coleta desses caminhos.
  systemd.tmpfiles.rules = [ "R /var/lib/attic-push" ];
}
