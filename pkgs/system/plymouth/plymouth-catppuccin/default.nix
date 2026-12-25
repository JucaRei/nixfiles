{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
}:
stdenvNoCC.mkDerivation {
  pname = "catppuccin-plymouth";
  version = "unstable-2026-04-28";

  src = fetchFromGitHub {
    owner = "catppuccin";
    repo = "plymouth";
    rev = "198eba2071d80e4a23b8f51a5859e8f4acf8de6c";
    hash = "sha256-2hGe8VOj1EhpwX51q8AcTfuVBByEHskBj89FX5YZqXc=";
  };

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/plymouth
    cp -r themes $out/share/plymouth/

    for i in frappe latte macchiato mocha; do
    	cat themes/catppuccin-$i/catppuccin-$i.plymouth | sed "s@\/usr\/@$out\/@" > $out/share/plymouth/themes/catppuccin-$i/catppuccin-$i.plymouth
    done

    runHook postInstall
  '';

  meta = {
    description = "Soothing pastel theme for Plymouth";
    homepage = "https://github.com/catppuccin/plymouth";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ fufexan ];
    platforms = lib.platforms.linux;
  };
}
