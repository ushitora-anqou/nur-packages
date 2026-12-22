{
  lib,
  stdenv,
  fetchurl,
  replaceVars,
  makeWrapper,
  bash,
  util-linuxMinimal,
  gnugrep,
  coreutils,
  autoPatchelfHook,
  zlib,
  jdk25_headless,
  versionCheckHook,
}: let
  info = lib.splitString "-" stdenv.hostPlatform.system;
  arch = lib.elemAt info 0;
  plat = lib.elemAt info 1;
  hashes = {
    x86_64-linux = "sha512-3OrqAxjcqmKu41l6EqnNXj9GDvOlh5edNJqtcO3E2wl/AzEvGndOZ9hBSJM/FUlL6JaZHdFOYhH+meknAzEDHw==";
    aarch64-linux = "sha512-U8qRHdjD42SKMZg2ClCcDF78PdoZOw29xrc/YnV+1SO4l1iYrGlQxkXF/XLbu6zhwQ5oDNrhGOIJmbLuBt4rJQ==";
    aarch64-darwin = "sha512-zFka8rMnjsT0xLIGQaYJml2AAbDHoSD2zB9/RT9l3LWz17oY5miqO6iG8F9Twhg1IJ6ClKWmPUlv2IxnbH1aog==";
  };
in
  stdenv.mkDerivation (finalAttrs: {
    pname = "elasticsearch";
    version = "8.19.27";

    __structuredAttrs = true;
    strictDeps = true;

    src = fetchurl {
      url = "https://artifacts.elastic.co/downloads/elasticsearch/${finalAttrs.pname}-${finalAttrs.version}-${plat}-${arch}.tar.gz";
      hash = hashes.${stdenv.hostPlatform.system} or (throw "Unknown architecture");
    };

    nativeBuildInputs =
      [
        makeWrapper
      ]
      ++ lib.optional (!stdenv.hostPlatform.isDarwin) autoPatchelfHook;

    buildInputs = [
      bash
      util-linuxMinimal
      zlib
    ];

    runtimeDependencies = [zlib];

    patches = [
      (replaceVars ./elasticsearch-env.patch {jdk = jdk25_headless;})
    ];

    installPhase = ''
      runHook preInstall

      mkdir -p $out
      cp -R bin config lib modules plugins $out

      chmod +x $out/bin/*

      wrapProgram $out/bin/elasticsearch \
        --prefix PATH : "${
        lib.makeBinPath [
          util-linuxMinimal
          coreutils
          gnugrep
        ]
      }"

      runHook postInstall
    '';

    nativeInstallCheckInputs = [versionCheckHook];
    versionCheckProgramArg = "--version";
    doInstallCheck = true;

    passthru.updateScript = ./update.sh;

    meta = {
      description = "Open Source, Distributed, RESTful Search Engine";
      sourceProvenance = with lib.sourceTypes; [
        binaryBytecode
        binaryNativeCode
      ];
      license = with lib.licenses;
        OR [
          agpl3Only
          elastic20
          sspl
        ];
      platforms = lib.attrNames hashes;
      maintainers = with lib.maintainers; [
        kiara
        basvandijk
      ];
      mainProgram = "elasticsearch";
    };
  })
