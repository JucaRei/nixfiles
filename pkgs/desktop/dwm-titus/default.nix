{
  stdenv,
  pkg-config,
  python3,
  libx11,
  libxft,
  libxinerama,
  libxrender,
  libxcursor,
  libxcb,
  imlib2,
  fontconfig,
  freetype,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "dwm-titus";
  version = "0.7.2";

  src = ./src;

  nativeBuildInputs = [
    pkg-config
    python3
  ];

  # Dependências declaradas em config.mk / PKG_MODULES
  buildInputs = [
    libx11
    libxft
    libxinerama
    libxrender
    libxcursor
    libxcb
    imlib2
    fontconfig
    freetype
  ];

  makeFlags = [
    "PKG_CONFIG=${pkg-config}/bin/pkg-config"
    "PREFIX=$(out)"
    "MANPREFIX=$(out)/share/man"
  ];

  preInstall = ''
    mkdir -p $out/bin $out/share/man/man1
  '';

  postInstall = ''
    mkdir -p $out/bin $out/share/dwm-titus/scripts $out/share/dwm-titus/config
    if [ -d ./scripts ]; then
      find ./scripts -maxdepth 1 -type f -exec cp -f {} $out/bin/ \;
      cp -rf ./scripts/* $out/share/dwm-titus/scripts/ 2>/dev/null || true
      cp -rf ./config/* $out/share/dwm-titus/config/ 2>/dev/null || true
      chmod +x $out/bin/* || true
    elif [ -d "${finalAttrs.src}/scripts" ]; then
      find "${finalAttrs.src}/scripts" -maxdepth 1 -type f -exec cp -f {} $out/bin/ \;
      cp -rf "${finalAttrs.src}/scripts"/* $out/share/dwm-titus/scripts/ 2>/dev/null || true
      cp -rf "${finalAttrs.src}/config"/* $out/share/dwm-titus/config/ 2>/dev/null || true
      chmod +x $out/bin/* || true
    fi
  '';

  passthru = {
    inherit (finalAttrs) src;
  };
})
