# Padrões (catppuccin-mocha, accent blue, Super, ~/Pictures/Wallpapers) vêm do perfil.
# Declare aqui apenas o que for específico desta máquina.
{
  desktop.monitors = [
    {
      name = "eDP-1";
      width = 1366;
      height = 768;
      refresh = 60;
      primary = true;
    }
  ];

  system.programs = {
    browsers = {
      chromium = {
        enable = true;
        version = "vivaldi";
      };
      psd.enable = false;
    };
    multimedia.mpv.profile = "low-ram";
  };

  programs.antigravity-cli.enable = true;
}
