{
  stdenvNoCC,
  imagemagick,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  name = "juca-avatar";
  phases = [
    "installPhase"
    "fixupPhase"
  ];

  src = ./juca.jpg;

  installPhase = ''
    mkdir -p "$out/share/faces" "$out/share/sddm/faces"
    cp "${finalAttrs.src}" "$out/share/faces/juca.jpg"
    ${imagemagick}/bin/convert \
      -define colorspace:auto-grayscale=false \
      "${finalAttrs.src}" "png:$out/share/sddm/faces/juca.face.icon"
  '';
})
