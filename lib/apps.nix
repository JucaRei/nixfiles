# lib/apps.nix — Helpers compartilhados de instalação declarativa por nome (my.apps).
{ lib }:

let
  channels = [
    "stable"
    "unstable"
    "older"
  ];
in
{
  inherit channels;

  mkOptions = {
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
        "Lista de programas GUI para instalar pelo nome (com aceleração gráfica automática no Home Manager)."
        [
          "firefox"
          "vlc"
        ];
  };

  resolvePackages =
    {
      pkgs,
      cfg,
      guiWrapper ? lib.id,
    }:
    let
      packageSets = {
        stable = pkgs;
        inherit (pkgs) unstable older;
      };

      resolveOne =
        isGui: name:
        let
          channel = cfg.channels.${name} or cfg.channel;
          pkg =
            packageSets.${channel}.${name}
              or (throw "O pacote '${name}' não foi encontrado no canal '${channel}'. Procure o nome correto com: ./scripts/nx search ${name} (ou em search.nixos.org).");
        in
        if isGui then guiWrapper pkg else pkg;
    in
    (map (resolveOne false) cfg.cli) ++ (map (resolveOne true) cfg.gui);
}
