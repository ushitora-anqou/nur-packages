{
  lib,
  stdenvNoCC,
  fetchurl,
  unzip,
}: let
  # analysis-sudachi と違い、Elastic 公式の配布物はバージョン完全一致の zip が
  # 提供されるため、ビルド不要で fetchurl するだけでよい。
  esVersion = "8.19.25";
in
  stdenvNoCC.mkDerivation {
    pname = "elasticsearch-analysis-icu";
    version = esVersion;

    src = fetchurl {
      url = "https://artifacts.elastic.co/downloads/elasticsearch-plugins/analysis-icu/analysis-icu-${esVersion}.zip";
      hash = "sha256-wz1E0x7kCQN/MGrUjJI6rYsyZVAav7F+DCTSdOaLlsE=";
    };

    dontUnpack = true;
    nativeBuildInputs = [unzip];

    installPhase = ''
      runHook preInstall

      # services.elasticsearch の plugins option は、各パッケージが
      # plugins/<plugin-name>/ という layout を持つことを期待する
      # (nixpkgs の elasticsearchPlugins と同じ規約)。
      mkdir -p $out/plugins/analysis-icu
      unzip $src -d $out/plugins/analysis-icu

      runHook postInstall
    '';

    meta = {
      description = "ICU Analysis plugin for Elasticsearch (integrates the Lucene ICU module)";
      homepage = "https://github.com/elastic/elasticsearch/tree/main/plugins/analysis-icu";
      license = lib.licenses.asl20;
      platforms = lib.platforms.unix;
    };
  }
