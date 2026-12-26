# lib/my.nix — Composição única de `lib.my` usada por hosts, módulos e options-doc.
{ lib }:

(import ./options.nix { inherit lib; })
// (import ./import-dir.nix { inherit lib; })
// {
  apps = import ./apps.nix { inherit lib; };
  desktops = import ./desktops.nix;
  desktopTypes = import ./desktop-types.nix { inherit lib; };
  disk = {
    btrfs = import ./disk/btrfs.nix;
  };
  nixSettings = import ./nix-settings.nix;
  theme = import ../modules/home-manager/desktop/theme/lib.nix { inherit lib; };
}
