# Programas instalados nesta máquina.
# Adicione ou remova nomes e rode: ./scripts/nx apply
# Programas com janela (GUI) recebem aceleração gráfica automaticamente.
{
  my.apps.channel = "stable";

  my.apps.channels = {
    opencode-desktop = "unstable";
  };

  my.apps.cli = [
    "intel-media-driver"
    "scrcpy"
    "solaar"
  ];

  my.apps.gui = [
    "mdhero"
    "antigravity-app"
    "rustdesk"
    "obsidian"
    "opencode-desktop"
  ];
}
