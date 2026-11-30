# Entry point for rocinante host configuration
_: {
  imports = [
    ./settings.nix
    ./apps.nix
    ./avancado.nix
  ];
}
