# Custom packages, that can be defined similarly to ones from nixpkgs
# You can build them using 'nix build .#example'

pkgs:
let
  atticPush = pkgs.callPackage ./system/attic-push {
    attic-client = pkgs.unstable.attic-client;
  };
in
{
  # Images
  juca-avatar = pkgs.callPackage ./desktop/avatar/juca-avatar { };

  # Browser
  thorium = pkgs.callPackage ./desktop/thorium { };

  # Desktop
  nautilus-annotations = pkgs.callPackage ./desktop/gnome/nautilus/nautilus-annotations { };

  # rtl8188gu = pkgs.callPackage ./system/kernel/rtl8188gu { };

  # Grub
  grub-catppuccin = pkgs.callPackage ./system/grub/grub-catppuccin { };
  cyberre = pkgs.callPackage ./system/grub/cyberre { };

  # Kernel
  # linuxPackages_xanmod_stable = pkgs.callPackage ./system/kernel/xanmod { };

  # Themes
  sddm-theme-abstractdark =
    pkgs.callPackage ./system/display-managers/sddm/themes/sddm-theme-abstractdark
      { };
  breeze-hacked-cursor = pkgs.callPackage ./desktop/themes/pointers/breeze-hacked-cursor { };

  # Display Managers

  # Plymouth
  plymouth-catppuccin = pkgs.callPackage ./system/plymouth/plymouth-catppuccin { };
  plymouth-themes = pkgs.callPackage ./system/plymouth/plymouth-themes { };

  # Tools
  antigravity-app = pkgs.callPackage ./desktop/tools/antigravity-app { };
  antigravity = pkgs.callPackage ./desktop/tools/antigravity-app { };
  bsp-layout = pkgs.callPackage ./desktop/bspwm/bsp-layout { };
  heynote = pkgs.callPackage ./desktop/tools/heynote { };
  mdhero = pkgs.callPackage ./desktop/tools/mdhero { };
  # advmvcp = pkgs.callPackage ./tools/advmvcp { };
  cloneit = pkgs.callPackage ./tools/cloneit { };
  image-colorizer = pkgs.python3Packages.callPackage ./tools/image-colorizer { };
  vv = pkgs.callPackage ./tools/vv { };
  ladder = pkgs.callPackage ./tools/ladder { };
  nixos-tweaker = pkgs.callPackage ./tools/nixos-tweaker { };
  docker-compose-check = pkgs.callPackage ./tools/docker-compose-check { };
  nixpkgs-plus = pkgs.callPackage ./tools/nixfmt-plus { };
  options-doc = pkgs.callPackage ./tools/options-doc { };
  nx = pkgs.callPackage ./tools/nx { };
  nix-capped = pkgs.callPackage ./tools/nix-capped { };
  nix-check-capped = pkgs.callPackage ./tools/nix-check-capped {
    nix-capped = pkgs.callPackage ./tools/nix-capped { };
  };

  # Attic
  attic-push = atticPush;
  attic-push-tests = pkgs.callPackage ./system/attic-push/tests.nix { };

  # post-build-hook do daemon; os módulos sobrescrevem `user`/`home`/`stateDir`
  # com os valores do host (os padrões aqui são só fallback para o usuário juca).
  attic-push-daemon-hook = pkgs.callPackage ./system/attic-push/hook-daemon.nix {
    attic-push = atticPush;
  };

  # Browser front-end
  headscale-ui = pkgs.callPackage ./tools/headscale-ui { };
  vuetorrent-ui = pkgs.callPackage ./tools/vuetorrent-ui { };

  # Local fonts
  # - https://yildiz.dev/posts/packing-custom-fonts-for-nixos/
  abel = pkgs.callPackage ./fonts/abel { };
  apple-fonts = pkgs.callPackage ./fonts/apple-fonts { };
  bebasNeue = pkgs.callPackage ./fonts/bebasNeue { };
  bebas-neue-2014-font = pkgs.callPackage ./fonts/bebas-neue-2014-font { };
  bebas-neue-2018-font = pkgs.callPackage ./fonts/bebas-neue-2018-font { };
  bebas-neue-pro-font = pkgs.callPackage ./fonts/bebas-neue-pro-font { };
  bebas-neue-rounded-font = pkgs.callPackage ./fonts/bebas-neue-rounded-font { };
  bebas-neue-semi-rounded-font = pkgs.callPackage ./fonts/bebas-neue-semi-rounded-font { };
  boycott-font = pkgs.callPackage ./fonts/boycott-font { };
  commodore-64-pixelized-font = pkgs.callPackage ./fonts/commodore-64-pixelized-font { };
  digital-7-font = pkgs.callPackage ./fonts/digital-7-font { };
  dirty-ego-font = pkgs.callPackage ./fonts/dirty-ego-font { };
  fantezy-font = pkgs.callPackage ./fonts/fantezy-font { };
  feather = pkgs.callPackage ./fonts/feather { };
  fixedsys-core-font = pkgs.callPackage ./fonts/fixedsys-core-font { };
  fixedsys-excelsior-font = pkgs.callPackage ./fonts/fixedsys-excelsior-font { };
  impact-label-font = pkgs.callPackage ./fonts/impact-label-font { };
  mocha-mattari-font = pkgs.callPackage ./fonts/mocha-mattari-font { };
  monaco = pkgs.callPackage ./fonts/monaco { };
  noto-sans-arabic = pkgs.callPackage ./fonts/noto-sans-arabic { };
  phospor = pkgs.callPackage ./fonts/phospor { };
  poppins-font = pkgs.callPackage ./fonts/poppins-font { };
  font-dubai = pkgs.callPackage ./fonts/dubai { };
  pragmasevka = pkgs.callPackage ./fonts/pragmasevka { };
  pragmatapro = pkgs.callPackage ./fonts/pragmatapro { };
  twilio-sans-mono-nerd-font = pkgs.callPackage ./fonts/twilio-sans-mono-nerd-font { };
  spaceport-2006-font = pkgs.callPackage ./fonts/spaceport-2006-font { };
  zx-spectrum-7-font = pkgs.callPackage ./fonts/zx-spectrum-7-font { };

  # Scripts
  font-search = pkgs.callPackage ./fonts/font-search { };
  whereis-nix = pkgs.callPackage ./tools/whereis-nix { };

  # Security
  warsaw-bin = pkgs.callPackage ./system/security/banking/warsaw-bin { };
}
