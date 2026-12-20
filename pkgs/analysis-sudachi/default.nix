{
  elasticsearch,
  fetchFromGitHub,
  gradle,
  lib,
  stdenvNoCC,
  unzip,
  fetchurl,
}: let
  esVersion = elasticsearch.version;
  pluginVersion = "3.6.0";
  sudachiVersion = "0.8.0";
  sudachiJSON = fetchurl {
    url = "https://raw.githubusercontent.com/WorksApplications/Sudachi/v${sudachiVersion}/src/main/resources/sudachi.json";
    hash = "sha256-3PVrSPW+YznX9DYtFJ7S9pI07F2BdHPC7dmjZfrfM7M=";
  };
  charDef = fetchurl {
    url = "https://raw.githubusercontent.com/WorksApplications/Sudachi/v${sudachiVersion}/src/main/resources/char.def";
    hash = "sha256-5YC1PscSIqWx1JNVUDrBPoGb9V5h7aXHNuEHgRA2wwA=";
  };
in
  stdenvNoCC.mkDerivation (finalAttrs: {
    pname = "elasticsearch-analysis-sudachi";
    version = "${esVersion}-${pluginVersion}";

    src = fetchFromGitHub {
      owner = "WorksApplications";
      repo = "elasticsearch-sudachi";
      rev = "v${pluginVersion}-es-8.18-plus";
      hash = "sha256-hPmHPZjSS+uHxJyLACWAMUkbp4j3fDst+dsUHi7wuc4=";
    };

    patches = [
      ./remove-spotless-ratchet.patch # skip the spotless git check
    ];

    nativeBuildInputs = [
      gradle
      unzip
    ];

    mitmCache = gradle.fetchDeps {
      pkg = finalAttrs.finalPackage;
      # update by `$(nix-build -A elasticsearchPlugins.analysis-sudachi.mitmCache.updateScript)`
      data = ./deps.json;
    };

    gradleFlags = ["-PengineVersion=es:${esVersion}"];
    gradleBuildTask = "distZip";

    installPhase = ''
      runHook preInstall

      mkdir -p $out/plugins/analysis-sudachi
      unzip "build/distributions/elasticsearch-${esVersion}-analysis-sudachi-${pluginVersion}.zip" \
        -d $out/plugins/analysis-sudachi

      mkdir -p $out/config/sudachi
      install -m 0644 ${charDef} $out/config/sudachi/char.def
      install -m 0644 ${sudachiJSON} $out/config/sudachi/sudachi.json

      runHook postInstall
    '';

    meta = {
      description = "The Japanese analysis plugin for elasticsearch";
      homepage = "https://github.com/WorksApplications/elasticsearch-sudachi";
      license = lib.licenses.asl20;
      platforms = lib.platforms.unix;
    };
  })
