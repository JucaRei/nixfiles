{
  lib,
  stdenv,
  fetchzip,
  nix-update-script,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "vuetorrent";
  version = "2.40.0";

  src = fetchzip {
    name = "vuetorrent-${finalAttrs.version}.zip";
    url = "https://github.com/VueTorrent/VueTorrent/releases/download/v${finalAttrs.version}/vuetorrent.zip";
    hash = "sha256-Bh8vry9Of0xGQT6IP64HKJHvBha7iMZBLJkldNREHzk=";
  };

  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/
    cp -r public/ $out/share/

    runHook postInstall
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "The sleekest looking WEBUI for qBittorrent made with Vuejs";
    homepage = "https://github.com/VueTorrent/VueTorrent";
    license = lib.licenses.gpl3Only;
    maintainers = with lib.maintainers; [ azuwis ];
    platforms = lib.platforms.all;
  };
})
