# lib/nix-settings.nix — Fonte única de configurações do Nix/Lix para NixOS e Home Manager.
{
  substituters = [
    "https://cache.nixos.org"
    "https://nix-community.cachix.org"
    "http://attic.home.lan/homelab"
    "https://attic.jucalab.duckdns.org/homelab"
  ];

  trusted-public-keys = [
    "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
    "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
    "homelab:j4Isq2m7uXSwLr0hZon1uFg7yml10VDXsyEsji735H0="
  ];

  common = {
    warn-dirty = false;
    auto-optimise-store = true;
    connect-timeout = 3;
    fallback = true;
  };
}
