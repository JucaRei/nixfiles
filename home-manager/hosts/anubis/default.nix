# Entry point for anubis host configuration
_: {
  imports = [
    ./settings.nix
    ./apps.nix
    ./avancado.nix
  ];
}
