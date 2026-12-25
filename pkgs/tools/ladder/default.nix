{
  lib,
  buildGoModule,
  fetchFromGitHub,
}:
buildGoModule rec {
  pname = "ladder";
  version = "0.0.23";

  src = fetchFromGitHub {
    owner = "kubero-dev";
    repo = "ladder";
    rev = "v${version}";
    hash = "sha256-p0RV0G341GgsBG5ubS22oS7N1d28D4rY9AmfKYQCR8s=";
  };

  postPatch = ''
    echo "v${version}" >handlers/VERSION
  '';

  vendorHash = "sha256-Te4zk62svZSNHzgcvD6wkMT0BACcvlr2YKWQOHeHlr4=";

  ldflags = [
    "-s"
    "-w"
  ];

  postInstall = ''
    mv $out/bin/cmd $out/bin/ladder
  '';

  meta = with lib; {
    description = "Alternative to 12ft.io. Bypass paywalls with a proxy ladder and remove CORS headers from any URL";
    homepage = "https://github.com/kubero-dev/ladder";
    license = licenses.gpl3Only;
    maintainers = with maintainers; [ jpetrucciani ];
    mainProgram = "ladder";
  };
}
