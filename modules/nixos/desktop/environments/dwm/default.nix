# What it is: DWM window manager system integration for NixOS (X11 session wrapper, polkit, brightnessctl).
# How to enable: Set `desktop = "dwm";` in hosts.nix.
# Example: desktop = "dwm";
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
        windowManager.dwm = {
          enable = true;
          package = pkgs.writeShellScriptBin "dwm" ''
            if [ -f "$HOME/.local/bin/start-dwm" ]; then
              exec "$HOME/.local/bin/start-dwm"
            elif [ -f "$HOME/.xsession" ]; then
              exec "$HOME/.xsession"
            else
              exec ${pkgs.dwm}/bin/dwm "$@"
            fi
          '';
        };
      };
      displayManager.defaultSession = mkDefault "none+dwm";
      blueman.enable = mkDefault true;
      udev.packages = [ pkgs.brightnessctl ];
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
        # Window manager básico, polkit e locker no nível do sistema (demais apps vêm do Home Manager)
        dmenu
        slstatus
        polkit_gnome
        betterlockscreen
        i3lock-color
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
