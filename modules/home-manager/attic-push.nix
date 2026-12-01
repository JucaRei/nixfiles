{ pkgs, ... }:

{
  home.packages = [
    pkgs.unstable.attic-client
    pkgs.attic-push
  ];
}
