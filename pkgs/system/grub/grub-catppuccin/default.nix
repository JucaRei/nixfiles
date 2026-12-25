{ pkgs, ... }:
pkgs.stdenv.mkDerivation {
  name = "catppuccin-mocha-grub-theme";
  src = pkgs.fetchFromGitHub {
    owner = "catppuccin";
    repo = "grub";
    rev = "0a37ab19f654e77129b409fed371891c01ffd0b9";
    hash = "sha256-jgM22pvCQvb0bjQQXoiqGMgScR9AgCK3OfDF5Ud+/mk=";
  };
  installPhase = ''
    mkdir -p $out/
    cp -r src/catppuccin-mocha-grub-theme/* $out
  '';
}
