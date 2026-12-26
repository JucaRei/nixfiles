{ writeShellScriptBin }:

writeShellScriptBin "nix-capped" (builtins.readFile ../../../scripts/nix-capped)
