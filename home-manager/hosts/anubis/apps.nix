# Programas instalados nesta máquina.
# Adicione ou remova nomes e rode: ./scripts/nx apply
# Também é possível usar: ./scripts/nx apps add <nome>
{
  my.apps = {
    cli = [
      "direnv"
      "nix-direnv"
      "nil"
      "nh"
      "libva-utils"
      "intel-gpu-tools"
      "scrcpy"
      "gpu-screen-recorder-gtk"
    ];

    gui = [
      "antigravity-app"
      "obsidian"
    ];
  };
}
