{
  lib,
  stdenv,
  fetchurl,
  makeWrapper,
  openjdk25,
  autoPatchelfHook,
  zlib,
}: let
  version = "8.19.26";

  tarball = let
    dist =
      {
        x86_64-linux = {
          urlSuffix = "linux-x86_64";
          hash = "sha256-dBwBHDMVWgpSVxdDZihHYvL1+DjHgeyCjwF2Oy9S2vw=";
        };
        aarch64-linux = {
          urlSuffix = "linux-aarch64";
          hash = "sha256-6esKGqob++RlM/fePXXnNeDtQpq2xtfkr72FdvOKeVk=";
        };
      }.${
        stdenv.hostPlatform.system
      } or (throw "unsupported system: ${stdenv.hostPlatform.system}");
  in
    fetchurl {
      url = "https://artifacts.elastic.co/downloads/elasticsearch/elasticsearch-${version}-${dist.urlSuffix}.tar.gz";
      inherit (dist) hash;
      # fetchurl はデフォルトで preferLocalBuild = true だが、それだと ci.nix
      # の isCacheable に引っかかって NUR CI が cachix に push してくれない。
      # elasticsearch8-src 経由で CI にキャッシュさせるため無効化する。
      preferLocalBuild = false;
    };
in
  # nixpkgs の elasticsearch (7.17.27) は EOL + CVE 登録済みで、かつ 8.x 系は
  # SSPL/Elastic License 2.0 のため nixpkgs から除去されている。そのため
  # Elastic 公式の tarball から自前でパッケージする。
  # 構成は nixpkgs の pkgs/servers/search/elasticsearch/7.x.nix が原型。
  stdenv.mkDerivation {
    pname = "elasticsearch";
    inherit version;
    src = tarball;

    # NixOS の services.elasticsearch モジュールは ES_HOME を dataDir に向けて
    # 動作する前提 (lib / modules / plugins は dataDir への symlink)。素の
    # elasticsearch-env は ES_HOME をスクリプトの配置場所 (= read-only な nix
    # store) から推定するため、7.x の es-home-6.x.patch と同様に環境変数の
    # ES_HOME を必須化する。
    patches = [./es-home-8.x.patch];

    nativeBuildInputs = [
      makeWrapper
      autoPatchelfHook
    ];

    buildInputs = [
      # lib/platform/linux-*/libvec.so が libstdc++ を必要とする。
      stdenv.cc.cc
      zlib
    ];

    installPhase = ''
      runHook preInstall

      mkdir -p $out
      # jdk/ は同梱 JDK。ここでは除外し、ES_JAVA_HOME で nixpkgs の
      # openjdk25 を使わせる。bin/ の起動スクリプトは ES_JAVA_HOME が
      # セットされている場合はそれを優先する (JAVA_HOME は無視される)。
      # openjdk25 にする理由: ES 8.19 は JDK 23 未満で
      # -Djava.locale.providers=SPI,COMPAT を注入し (SystemJvmOptions)、SPI が
      # IsoCalendarDataProvider をインスタンス化する際に 8.18+ の entitlements
      # フレームワークが JVM グローバル状態の変更として拒否して起動に失敗する
      # (JDK 23+ では COMPAT 相当が CLDR に置き換わり問題が起きない)。
      # 同梱 JDK が 27 なのもこのため。
      cp -R bin config lib modules plugins $out

      chmod +x $out/bin/*
      chmod -x $out/bin/elasticsearch-sql-cli-${version}.jar

      runHook postInstall
    '';

    postFixup = ''
      # 7.x.nix と同じく、NixOS の services.elasticsearch モジュールと
      # 手動デバッグで使う 2 つの CLI だけ ES_JAVA_HOME を固定する。
      # (elasticsearch-cli / elasticsearch-env / elasticsearch-env-from-file は
      # source されるライブラリスクリプトなので wrap してはいけない。
      # elasticsearch-sql-cli-*.jar はスクリプトではないので wrap しない。)
      for f in elasticsearch elasticsearch-plugin; do
        wrapProgram $out/bin/$f --set ES_JAVA_HOME "${openjdk25}"
      done
    '';

    passthru = {
      # 8.x 系は meta.license が非 free のため ci.nix の対象外 (ビルドされず
      # キャッシュされない)。かわりに tarball の fetchurl (FOD) を
      # elasticsearch8-src としてトップレベル attr からも公開し、CI に
      # キャッシュさせる。サーバー本体のアンパックビルドは消費側が行う。
      src = tarball;
    };

    meta = {
      description = "Open Source, Distributed, RESTful Search Engine (8.x, self-packaged)";
      homepage = "https://www.elastic.co/elasticsearch";
      sourceProvenance = with lib.sourceTypes; [
        binaryBytecode
        binaryNativeCode
      ];
      license = lib.licenses.elastic20;
      platforms = ["x86_64-linux" "aarch64-linux"];
    };
  }
