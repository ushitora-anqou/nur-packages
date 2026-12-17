{
  lib,
  stdenvNoCC,
  fetchurl,
  unzip,
}: let
  # elasticsearch-sudachi v3.6.0 が内包する Sudachi と同じバージョン。
  # cf. https://github.com/WorksApplications/elasticsearch-sudachi/releases/tag/v3.6.0
  sudachiVersion = "0.8.0";
  dictVersion = "20261015";

  # system_core.dic。Sudachi 0.8.x 用の辞書フォーマットバージョンは V0。
  # cf. https://github.com/WorksApplications/SudachiDict#dictionary-format-version
  # V0 のバイナリは S3 からのみ配布されている (GitHub Releases の asset は
  # v202610 以降 V1 フォーマットで、Sudachi 0.8.0 では読めない)。
  dictZip = fetchurl {
    url = "https://sudachi.s3.ap-northeast-1.amazonaws.com/sudachidict/sudachi-dictionary-${dictVersion}-core.zip";
    hash = "sha256-cAEACyZgi+debVhQGwr6zyAg3lF25WfpsWp116qyEZk=";
  };

  # Sudachi 本体の resources に含まれる設定ファイル 2 つ。
  sudachiJson = fetchurl {
    url = "https://raw.githubusercontent.com/WorksApplications/Sudachi/v${sudachiVersion}/src/main/resources/sudachi.json";
    hash = "sha256-3PVrSPW+YznX9DYtFJ7S9pI07F2BdHPC7dmjZfrfM7M=";
  };
  charDef = fetchurl {
    url = "https://raw.githubusercontent.com/WorksApplications/Sudachi/v${sudachiVersion}/src/main/resources/char.def";
    hash = "sha256-5YC1PscSIqWx1JNVUDrBPoGb9V5h7aXHNuEHgRA2wwA=";
  };
in
  stdenvNoCC.mkDerivation {
    pname = "elasticsearch-sudachi-dictionary";
    version = dictVersion;

    # system_core.dic は elasticsearch の config ディレクトリ (config/sudachi/)
    # へ、sudachi.json / char.def と一緒に配置して使う。使う側の systemd
    # preStart がこの 3 ファイルを config にコピーする。
    # cf. https://github.com/WorksApplications/elasticsearch-sudachi#tokenizer
    dontUnpack = true;
    nativeBuildInputs = [unzip];

    installPhase = ''
      runHook preInstall

      mkdir -p $out/share/sudachi-dictionary
      unzip ${dictZip} '*/system_core.dic' -d $NIX_BUILD_TOP
      install -m 0644 \
        $NIX_BUILD_TOP/sudachi-dictionary-${dictVersion}/system_core.dic \
        $out/share/sudachi-dictionary/system_core.dic
      install -m 0644 ${sudachiJson} $out/share/sudachi-dictionary/sudachi.json
      install -m 0644 ${charDef} $out/share/sudachi-dictionary/char.def

      runHook postInstall
    '';

    meta = {
      description = "Sudachi dictionary (core) and settings for analysis-sudachi";
      homepage = "https://github.com/WorksApplications/SudachiDict";
      license = lib.licenses.asl20;
      platforms = lib.platforms.unix;
    };
  }
