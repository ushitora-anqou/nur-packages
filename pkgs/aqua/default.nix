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
  version = "2.67.0-lock.0";

  src = fetchFromGitHub {
    owner = "aquaproj";
    repo = "aqua";
    rev = "v${version}";
    hash = "sha256-FYADXXmgGajYVPEgC3BRUejGsCxxVU3V+nmdfz0M+Yw=";
  };

  vendorHash = "sha256-9EfrHa5UZoDgUshTjsy3mpkKUHBmSOuZnT5SAsCNWTA=";

  subPackages = ["./cmd/aqua"];

  env = {
    CGO_ENABLED = "0";
  };

  ldflags = [
    "-s -w -X main.version=v${version} -X main.revision=v${version} -X main.build=v${version}"
  ];

  # Command string, not a path: nix-update --use-update-script executes it
  # with the repository root as the working directory, and the script must
  # run from the real checkout.
  passthru.updateScript = "pkgs/aqua/update.sh";

  meta = with lib; {
    description = " Declarative CLI Version manager written in Go. Support Lazy Install, Registry, and continuous update with Renovate. CLI version is switched seamlessly";
    homepage = "https://github.com/aquaproj/aqua";
    license = licenses.mit;
  };
}
