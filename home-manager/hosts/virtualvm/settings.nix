# Padrões (catppuccin-mocha, accent blue, Super, ~/Pictures/Wallpapers) vêm do perfil.
# Declare aqui apenas o que for específico desta máquina.
{
  desktop.monitors = [
    {
      name = "Virtual-1";
      width = 1920;
      height = 1080;
      refresh = 60;
      primary = true;
    }
  ];

  system = {
    programs.browsers = {
      default = "firefox";
      firefox.enable = true;
    };
    services.podman = {
      enable = true;
      autoPrune.enable = true;
    };
  };
}
