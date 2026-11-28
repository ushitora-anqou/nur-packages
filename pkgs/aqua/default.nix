{
  lib,
  stdenv,
  fetchFromGitHub,
  buildGoModule,
  go_1_27,
}:
# aqua's go.mod requires go >= 1.27.3, newer than the default go on some
# nixpkgs channels (1.26.x), so pin the go 1.27 toolchain.
buildGoModule.override {go = go_1_27;} rec {
  pname = "aqua";
  version = "2.40.0";

  src = fetchFromGitHub {
    owner = "aquaproj";
    repo = "aqua";
    rev = "v${version}";
    hash = "sha256-pl8de7eQVuhOdJ2kHIFZtYrIFPL7j7lcp2goe6c0i+k=";
  };

  vendorHash = "sha256-0GdnIGeZF2xJxqviszFcSq98QpbnyOkwsDiTiQaaUYU=";

  subPackages = ["./cmd/aqua"];

  env = {
    CGO_ENABLED = "0";
  };

  ldflags = [
    "-s -w -X main.version=v${version} -X main.revision=v${version} -X main.build=v${version}"
  ];

  meta = with lib; {
    description = " Declarative CLI Version manager written in Go. Support Lazy Install, Registry, and continuous update with Renovate. CLI version is switched seamlessly";
    homepage = "https://github.com/aquaproj/aqua";
    license = licenses.mit;
  };
}
