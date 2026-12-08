{
  cmake,
  fetchFromGitHub,
  libxkbcommon,
  openssl,
  pkg-config,
  rustPlatform,
  kdePackages,
  fcitx5,
}:
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "karukan";
  version = "0.1.0-unstable-2026-12-06";

  # out: fcitx5 addon
  # cli: command line tools (karukan-dict, sudachi-dict, ajimee-bench,
  #      karukan-server, karukan-imserver)
  outputs = [
    "out"
    "cli"
  ];

  src = fetchFromGitHub {
    owner = "togatoga";
    repo = "karukan";
    rev = "9e98d966d2481d2aefe9910416ce78778462fca6";
    hash = "sha256-fZHr2hObJ2me73jcXFvBYaJLE4Kbu7wmahFBJMvs2Fg=";
  };

  cargoHash = "sha256-Wz/RO6wm9mjcyjPaUrFFXFj2DVqa1+D0qU04ih1xAMo=";

  # The Rust workspace is compiled exactly once and shared by both outputs, so
  # the `cargo build` run by the CMake addon build must resolve the exact same
  # units as ours, or cargo would recompile a large part of the graph:
  #
  # * Neither side may set RUSTFLAGS: fcitx5-addon's CMakeLists
  #   (KARUKAN_NATIVE, ON by default) wraps its `cargo build` with
  #   RUSTFLAGS="-C target-cpu=native" unless RUSTFLAGS is already set, so the
  #   option is turned off in cmakeFlags below.
  # * The package selection must match, too: upstream passes
  #   `-p karukan-fcitx5`, which resolves features for the fcitx5 crate graph
  #   only. That differs from the feature unification of a full workspace
  #   build (needed for the cli output) and would invalidate the fingerprints
  #   of shared dependencies (tokio, serde, llama-cpp-2, ...), recompiling
  #   them. The postPatch below drops `-p karukan-fcitx5` so both invocations
  #   build the same unit set.
  cmakeFlags = ["-DKARUKAN_NATIVE=OFF"];

  # nixpkgs-unstable's cargo-setup-hook exports AWS_LC_SYS_USE_SYSTEM=1 for
  # every Rust build, which makes aws-lc-sys require a system AWS-LC. Nixpkgs'
  # openssl does not ship the AWS-LC headers, so the build script panics with
  # "AWS_LC_SYS_USE_SYSTEM=1 requires a system-installed AWS-LC". Build the
  # vendored AWS-LC instead; no other crate in this workspace wants a system
  # library from that hook.
  dontCargoUseSystemLibs = true;

  nativeBuildInputs = [
    cmake
    kdePackages.extra-cmake-modules
    libxkbcommon
    pkg-config
    rustPlatform.bindgenHook # cf. https://github.com/NixOS/nixpkgs/issues/52447#issuecomment-1915060425
    fcitx5
  ];

  buildInputs = [
    kdePackages.extra-cmake-modules
    fcitx5
    libxkbcommon
    openssl
  ];

  doCheck = false;

  postPatch = ''
    # Make CMake's cargo invocation identical to ours in buildPhase (see the
    # comment on cmakeFlags). Building the whole workspace is a superset of
    # building karukan-fcitx5, so the custom target's semantics are preserved.
    substituteInPlace karukan-im/fcitx5/fcitx5-addon/CMakeLists.txt \
      --replace-fail "-p karukan-fcitx5" ""
  '';

  configurePhase = ''
    pushd karukan-im/fcitx5/fcitx5-addon
    cmakeConfigurePhase
    popd
  '';

  buildPhase = ''
    runHook preBuild

    # Compile the whole Rust workspace once (CLI binaries, karukan-imserver and
    # libkarukan_fcitx5.so). No `--target`: artifacts must land in
    # target/release/, where the CMake build expects the cdylib. Keep this
    # command identical to the one in fcitx5-addon's CMakeLists (modulo the
    # custom target wrapper) so the re-run below finds everything fresh.
    cargo build --release

    # Build the C++ addon. Its custom target re-runs `cargo build --release`,
    # which is now a no-op (everything is fresh), so only the C++ module is
    # compiled and linked.
    pushd karukan-im/fcitx5/fcitx5-addon
    cmake --build build
    popd

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p "$out" "$cli"

    # cli output: every executable produced by the workspace
    find target/release -maxdepth 1 -type f -executable \
      ! -regex '.*\.\(so\|so\..*\|a\|dylib\)' \
      -exec install -D -t "$cli/bin" {} +

    # out output: the fcitx5 addon (karukan.so, libkarukan_fcitx5.so,
    # addon/input method configs, metainfo, icons)
    pushd karukan-im/fcitx5/fcitx5-addon
    cmake --install build
    popd

    runHook postInstall
  '';

  # Command string, not a path: nix-update --use-update-script executes it
  # with the repository root as the working directory, and the script must
  # run from the real checkout.
  passthru.updateScript = "pkgs/karukan/update.sh";

  meta = {
    outputsToInstall = [
      "out"
      "cli"
    ];
  };
})
