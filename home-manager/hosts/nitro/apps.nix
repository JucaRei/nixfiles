# Programas instalados nesta máquina.
# Adicione ou remova nomes e rode: ./scripts/nx apply
# Programas com janela (GUI) recebem aceleração gráfica automaticamente.
{
  my.apps = {
    channel = "stable";

    channels = {
      opencode-desktop = "unstable";
    };

    cli = [
      "intel-media-driver"
      "scrcpy"
      # "solaar"
      "sshfs"
    ];

    gui = [
      "mdhero"
      "antigravity-app"
      "rustdesk"
      "obsidian"
      "opencode-desktop"
      "feishin"
      "pear-desktop"
    ];
  };
}
