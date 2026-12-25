{
  lib,
  stdenvNoCC,
  makeWrapper,
  file,
  imagemagick,
  fetchFromGitHub,
}:
# based off derivation for lsix
# https://github.com/NixOS/nixpkgs/blob/master/pkgs/tools/graphics/lsix/default.nix
stdenvNoCC.mkDerivation {
  pname = "vt-view";
  version = "unstable-2026-03-07";

  src = fetchFromGitHub {
    owner = "hackerb9";
    repo = "vv";
    rev = "74c0470a9177ee8cff627b50aa1af0d3163f53e3";
    hash = "sha256-DXd+zCgvZqsBmK3D+EBD6tnvjsxy7DcejUeDDSwcSUI=";
  };

  nativeBuildInputs = [ makeWrapper ];

  installPhase = ''
    runHook preInstall
    install -Dm755 vv -t $out/bin
    runHook postInstall
  '';

  postFixup = ''
    wrapProgram $out/bin/vv \
      --prefix PATH : ${
        lib.makeBinPath [
          file
          imagemagick
        ]
      }
  '';

  meta = {
    homepage = "https://github.com/hackerb9/vv";
    description = "A simple image viewer for video terminals capable of sixel graphics.";
    license = lib.licenses.gpl3;
    maintainers = [ lib.maintainers.iynaix ];
  };
}
