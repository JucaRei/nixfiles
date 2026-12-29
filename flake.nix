{
  description = "NixOS and Home Manager Configurations";

  inputs = {
    # Nix Packages
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixpkgs-older.url = "github:NixOS/nixpkgs/nixos-22.11";

    # Home-Manager
    home-manager.url = "github:nix-community/home-manager/release-26.05";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    # Custom Tooling & Databases
    nix-index-database.url = "github:Mic92/nix-index-database";
    nix-index-database.inputs.nixpkgs.follows = "nixpkgs";

    nixos-hardware.url = "github:NixOS/nixos-hardware";
    nixos-hardware.inputs.nixpkgs.follows = "nixpkgs";
    nix-flatpak.url = "github:gmodena/nix-flatpak/?ref=latest";
    nur.url = "github:nix-community/nur";
    nur.inputs.nixpkgs.follows = "nixpkgs-unstable";
    flake-schemas.url = "github:DeterminateSystems/flake-schemas";
    nixos-needsreboot.url = "github:wimpysworld/nixos-needsreboot";
    nixos-needsreboot.inputs.nixpkgs.follows = "nixpkgs";
    nixos-needsreboot.inputs.flake-schemas.follows = "flake-schemas";
    disko.url = "github:nix-community/disko";
    disko.inputs.nixpkgs.follows = "nixpkgs";
    nixgl.url = "github:nix-community/nixgl";
    nixgl.inputs.nixpkgs.follows = "nixpkgs";
    nix4vscode.url = "github:nix-community/nix4vscode";
    nix4vscode.inputs.nixpkgs.follows = "nixpkgs-unstable";

    mangowm = {
      url = "github:mangowm/mango";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sf-mono-liga-src.url = "github:shaunsingh/SFMono-Nerd-Font-Ligaturized";
    sf-mono-liga-src.flake = false;
  };

  outputs =
    { self, nixpkgs, ... }@inputs:
    let
      inherit (self) outputs;
      helper = import ./lib { inherit inputs outputs; };
      hosts = helper.mkHosts ./hosts.nix;
    in
    {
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

      # Custom packages accessible via 'nix build .#package'
      packages = helper.forAllSystems (
        system:
        let
          pkgsWithOverlays = import nixpkgs {
            localSystem = system;
            config = helper.nixpkgsConfig;
            overlays = builtins.attrValues self.overlays;
          };
        in
        (import ./pkgs) pkgsWithOverlays
      );

      # Formatter for .nix files ('nix fmt')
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

      # Automated checks run via 'nix flake check'
      checks = helper.mkChecks { inherit self inputs; };
    };
}
