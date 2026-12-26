# What it is: BSPWM window manager system integration for NixOS (X11, LightDM, polkit).
# How to enable: Set `desktop = "bspwm";` in hosts.nix.
# Example: desktop = "bspwm";
{ lib, pkgs, ... }:
let
  inherit (lib) mkDefault;
in
{
  config = {
    desktop = {
      display-servers.backend = "x11";
      display-managers.name = mkDefault "lightdm";
    };

    services = {
      xserver = {
        enable = true;
        windowManager.bspwm.enable = true;
      };
      displayManager.defaultSession = mkDefault "none+bspwm";
      touchegg.enable = mkDefault true;
      blueman.enable = mkDefault true;
    };

    security.polkit.enable = true;
    security.pam.services.i3lock = { };
    programs.dconf.enable = true;

    environment = {
      pathsToLink = [
        "/share/themes"
        "/share/icons"
        "/share/mime"
        "/share/desktop-directories"
      ];
      systemPackages = with pkgs; [
        # Sessão fallback e autenticação no nível do sistema (demais apps vêm do Home Manager)
        bspwm
        sxhkd
        polkit_gnome
        brightnessctl
        networkmanagerapplet
      ];
    };

    xdg.portal = {
      enable = true;
      xdgOpenUsePortal = true;
      extraPortals = with pkgs; [
        xdg-desktop-portal-gtk
      ];
      config.common.default = "*";
    };
  };
}
