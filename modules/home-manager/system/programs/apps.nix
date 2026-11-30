# What it is: Simple package installer for CLI and GUI applications by name.
# How to enable: Set `my.apps.cli = [ "..." ];` or `my.apps.gui = [ "..." ];` in apps.nix.
# Example: my.apps.cli = [ "htop" "ripgrep" ]; my.apps.gui = [ "firefox" ];
{
  config,
  lib,
  pkgs,
  nixGLWrapper ? lib.id,
  ...
}:

let
  cfg = config.my.apps;

  channels = [
    "stable"
    "unstable"
    "oldstable"
    "older"
  ];

  # "stable" é o nixpkgs do flake; os demais vêm dos overlays de canais extras.
  packageSets = {
    stable = pkgs;
    unstable = pkgs.unstable;
    oldstable = pkgs.oldstable;
    older = pkgs.older;
  };

  # Resolve o pacote no canal do programa (ou no canal padrão) com erro amigável.
  resolvePkg =
    isGui: name:
    let
      channel = cfg.channels.${name} or cfg.channel;
      pkg =
        packageSets.${channel}.${name}
          or (throw "O pacote '${name}' não foi encontrado no canal '${channel}'. Procure o nome correto com: ./scripts/nx search ${name} (ou em search.nixos.org).");
    in
    if isGui then nixGLWrapper pkg else pkg;
in
{
  options.my.apps = {
    channel =
      lib.my.mkEnumEx channels "stable"
        "Canal padrão do Nixpkgs usado pelos programas em my.apps.cli e my.apps.gui."
        "unstable";
    channels =
      lib.my.mkOptEx (lib.types.attrsOf (lib.types.enum channels)) { }
        "Canal por programa, sobrepondo my.apps.channel. Use o nome do pacote como chave."
        {
          opencode-desktop = "unstable";
        };
    cli = lib.my.mkListOfEx lib.types.str [ ] "Lista de programas CLI para instalar pelo nome." [
      "htop"
      "ripgrep"
    ];
    gui =
      lib.my.mkListOfEx lib.types.str [ ]
        "Lista de programas GUI para instalar pelo nome (com aceleração gráfica automática)."
        [
          "firefox"
          "vlc"
        ];
  };

  config = {
    home.packages = (map (resolvePkg false) cfg.cli) ++ (map (resolvePkg true) cfg.gui);
  };
}
