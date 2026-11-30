# Entry point for rocinante-vm host configuration
_: {
  imports = [
    ./settings.nix
    ./apps.nix
    ./avancado.nix
  ];
}
