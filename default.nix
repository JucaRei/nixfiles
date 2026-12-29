# default.nix — Entrada principal (compatível com Nix clássico sem flakes e com shim flake.nix)
# As dependências são gerenciadas pelo `tack` em ./.tack/pins.toml e ./.tack/pins.lock.json.
{
  self ? null,
  tackOverrides ? { },
}:
let
  inputs = (import ./.tack) { overrides = tackOverrides; };
  inherit (inputs) nixpkgs;

  # Quando avaliado diretamente (sem flake.nix), cria um store path limpo do repositório
  # para uso em checks (`fmt`, `shellcheck`, `settings`, `nx-tests`).
  repoSrc =
    if self != null then
      self
    else
      builtins.path {
        path = ./.;
        name = "nixfiles-source";
        filter = path: _type: baseNameOf path != ".git";
      };

  result =
    let
      effectiveSelf = if self != null then self else result // { outPath = repoSrc; };
      outputs = if self != null then self.outputs else result;
      helper = import ./lib { inherit inputs outputs; };
      hosts = helper.mkHosts ./hosts.nix;
    in
    {
      inherit inputs;
      inherit (hosts) homeConfigurations nixosConfigurations;

      # Development environment
      devShells = helper.forAllSystems (
        system:
        let
          pkgs = import nixpkgs {
            localSystem = system;
            config = helper.nixpkgsConfig;
          };
        in
        {
          default = import ./shell.nix { inherit pkgs; };
        }
      );

      # Custom packages & modifications exported as overlays
      overlays = import ./overlays { inherit inputs; };

      # Custom packages accessible via 'nix-build -A packages.x86_64-linux.<pkg>' ou 'nix build .#<pkg>'
      packages = helper.forAllSystems (
        system:
        let
          pkgsWithOverlays = import nixpkgs {
            localSystem = system;
            config = helper.nixpkgsConfig;
            overlays = builtins.attrValues outputs.overlays;
          };
        in
        (import ./pkgs) pkgsWithOverlays
      );

      # Formatter for .nix files ('nix fmt' ou 'nix-build -A formatter.x86_64-linux')
      formatter = helper.forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          nixfmtPkg = pkgs.nixfmt;
        in
        pkgs.writeShellScriptBin "nixfmt-wrapper" ''
          if [ $# -eq 0 ]; then
            exec find . -name "*.nix" -not -path "*/.git/*" -exec ${pkgs.lib.getExe nixfmtPkg} {} +
          elif [ "$1" = "--check" ]; then
            exec find . -name "*.nix" -not -path "*/.git/*" -exec ${pkgs.lib.getExe nixfmtPkg} --check {} +
          else
            exec ${pkgs.lib.getExe nixfmtPkg} "$@"
          fi
        ''
      );

      # Automated checks run via 'nix-build -A checks.x86_64-linux.<check>' ou 'nix flake check'
      checks = helper.mkChecks {
        self = effectiveSelf;
        inherit inputs;
      };
    };
in
result
