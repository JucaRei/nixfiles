{
  description = "NixOS and Home Manager Configurations (tack-pinned PoC)";

  # Todas as dependências estão pinadas em ./.tack/pins.toml e ./.tack/pins.lock.json.
  # Este shim mantém compatibilidade com `nix flake check`, `nixos-rebuild --flake` e `scripts/nx`.
  # Para uso puro sem flakes, use `default.nix` diretamente (ex.: `nix-build -A checks.x86_64-linux.fmt`).
  outputs =
    { self, ... }@args:
    builtins.removeAttrs (import ./default.nix {
      inherit self;
      tackOverrides = args.tackOverrides or { };
    }) [ "inputs" ];
}
