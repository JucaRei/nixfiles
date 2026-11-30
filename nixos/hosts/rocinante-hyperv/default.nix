# Entry point for rocinante-hyperv host configuration
_: {
  imports = [
    ./settings.nix
    ./apps.nix
    ./avancado.nix
  ];
}
