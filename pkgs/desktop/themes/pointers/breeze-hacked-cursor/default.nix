{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  inkscape,
  xcursorgen,
  accentColor ? null, # cyan details
  baseColor ? null, # dark background
  borderColor ? null, # grey border
  textColor ? null, # Used in X and Wayland logo cursors
  ...
}:
stdenvNoCC.mkDerivation {
  pname = "breeze-hacked-cursor";
  version = "unstable-2026-08-13";

  src = fetchFromGitHub {
    owner = "clayrisser";
    repo = "breeze-hacked-cursor-theme";
    rev = "900c93e87b909c99498d66a025223f098acfe799";
    hash = "sha256-hseom+9MtZeZwAzcq1HASnMKUS3k2YBVF+/ZyTdU8NQ=";
  };

  nativeBuildInputs = [
    inkscape
    xcursorgen
  ];

  postPatch = ''
    patchShebangs build.sh
    substituteInPlace Makefile \
      --replace "~/.icons" "$out/share/icons"
  ''
  + lib.optionalString (accentColor != null) ''
    substituteInPlace src/cursors.svg --replace "#79f5f3" "${accentColor}" # exceção: hex original do upstream
  ''
  + lib.optionalString (baseColor != null) ''
    substituteInPlace src/cursors.svg --replace "#192629" "${baseColor}" # exceção: hex original do upstream
  ''
  + lib.optionalString (borderColor != null) ''
    substituteInPlace src/cursors.svg --replace "#666666" "${borderColor}" # exceção: hex original do upstream
  ''
  + lib.optionalString (textColor != null) ''
    substituteInPlace src/cursors.svg --replace "#fcfcfc" "${textColor}" # exceção: hex original do upstream
    substituteInPlace src/cursors.svg --replace "#ffffff" "${textColor}" # exceção: hex original do upstream
  '';

  meta = with lib; {
    homepage = "https://github.com/clayrisser/breeze-hacked-cursor-theme";
    description = "Breeze Hacked cursor theme";
    license = licenses.gpl2;
    maintainers = with maintainers; [ anomalocaris ];
    platforms = platforms.linux;
  };
}
