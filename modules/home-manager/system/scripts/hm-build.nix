{ pkgs }:

pkgs.writeScriptBin "hm-build" ''
    #!${pkgs.stdenv.shell}

  FLAKE_DIR="''${NH_FLAKE:-$HOME/.dotfiles/nixfiles}"
    if [ -e "$FLAKE_DIR" ]; then
      all_cores=$(nproc)
      build_cores=$(${pkgs.uutils-coreutils-noprefix}/bin/printf "%.0f" $(echo "$all_cores * 0.75" | ${pkgs.bc}/bin/bc))
      echo "󰋜  Building Nix Home-manager with $build_cores cores"
      ${pkgs.nh}/bin/nh home build "$FLAKE_DIR" -- --impure --show-trace -vL --cores "$build_cores"
    else
      ${pkgs.uutils-coreutils-noprefix}/bin/echo "ERROR! No nixfiles found in $FLAKE_DIR"
    fi
''
