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
    x86_64-linux = "sha512-LB8Te6NzVfZTQB37cadh8KIMkqxlcHA1wRgTC8fKaJJAZwX5udSKU9xEvkGm+kN74FxkBfNXYigHBDuCwtl85A==";
    aarch64-linux = "sha512-b1dMvxnNL4NZD3KAXzf1sPg0T+8pcKCHc44dqA9MJ5R2/OEjz6cvAXI5yxfkTExRJ9WHui3qrYypu+4znFkh9Q==";
    aarch64-darwin = "sha512-f+/Mu9ZwqYAJil4CmD3QEWqr8H42iqohqkH8znnntxG7ATprrO6dREHqSSoN1YqnKirdn/IdAXpJR8l2J2jMJg==";
  };
in
  stdenv.mkDerivation (finalAttrs: {
    pname = "elasticsearch";
    version = "8.19.26";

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
