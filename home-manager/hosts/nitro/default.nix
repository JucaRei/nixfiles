# Entry point for nitro host configuration
_: {
  imports = [
    ./settings.nix
    ./apps.nix
    ./avancado.nix
  ];
}
