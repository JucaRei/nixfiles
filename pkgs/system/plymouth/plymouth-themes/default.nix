{
  lib,
  stdenv,
  fetchFromGitHub,
  pack ? 2,
  theme ? "green_blocks",
  ...
}:
stdenv.mkDerivation rec {
  pname = "plymouth-themes";
  version = "1.0.0";

  strictDeps = true;

  src = fetchFromGitHub {
    owner = "adi1090x";
    repo = "plymouth-themes";
    rev = "5d8817458d764bff4ff9daae94cf1bbaabf16ede";
    hash = "sha256-e3lRgIBzDkKcWEp5yyRCzQJM6yyTjYC5XmNUZZroDuw=";
  };

  configurePhase = ''
    runHook preConfigure
    mkdir -p $out/share/plymouth/themes
    runHook postConfigure
  '';

  installPhase = ''
    runHook preInstall
    cp -r ./pack_${toString pack}/${theme} $out/share/plymouth/themes
    sed -i 's;/usr/share;${placeholder "out"}/share;g' \
      $out/share/plymouth/themes/${theme}/${theme}.plymouth
    runHook postInstall
  '';

  meta = {
    description = "A collection of plymouth themes ported from Android.";
    inherit (src.meta) homepage;
    license = lib.licenses.gpl3;
    platforms = lib.platforms.linux;
  };
}
