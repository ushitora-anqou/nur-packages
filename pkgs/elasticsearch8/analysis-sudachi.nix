{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  unzip,
  git,
  openjdk17,
}: let
  esVersion = "8.19.26";
  pluginVersion = "3.6.0";
in
  # elasticsearch-sudachi v3.6.0 のリリース zip は ES 8.19.15 向けしか存在
  # しない。ES は起動時に plugin-descriptor.properties の elasticsearch.version
  # を実行中のバージョンと厳密比較するため (PluginsUtils.verifyCompatibility)、
  # バージョンが一致しないと 8.19.26 では起動拒否される。そのため engineVersion
  # を指定してソースからビルドする (Dockerfile と同じ手順)。
  #
  # FOD (fixed-output derivation) にしているのは、gradle がビルド時にネットワー
  # クから依存を取得するため。outputHash が固定されているのでキャッシュ可能で、
  # NUR CI が cachix (waq) に push したパスを全環境が共有できる。
  # FOD の出力パスは名前と outputHash のみから決まるため、x86_64 でビルドした
  # パスを aarch64 のビルドでもそのまま再利用できる (Java のビルド成果物は
  # アーキテクチャ非依存)。
  #
  # outputHash の安定性 (どの nixpkgs ブランチ・arch でビルドしても同じバイト列
  # になること) について:
  # - 成果物の jar は Kotlin (2.3.0, Maven Central から固定版を取得) でコンパイル
  #   され、jvmTarget 17 に固定されている。kotlinc の出力はそれを実行した JDK の
  #   バージョンに依存しないため、JDK (openjdk17) が nixpkgs ブランチ間で多少
  #   異なっていても成果物は変わらない。
  # - Java ソース (もしあれば) は javac --release 17 でコンパイルされるため、
  #   出力は 17.0.x のパッチバージョンを跨いでも実務上安定する。
  # - 依存 jar はすべて Maven Central の正確なバージョン固定。
  # - gradle は wrapper (8.14) が固定版をダウンロードする。
  # - jar/zip のエントリのタイムスタンプと順序は init.gradle で固定値にする
  #   (下記参照)。
  # なお生の Adoptium tarball を JDK に使う方法は、glibc の動的ローダーパスが
  # nix のビルド sandbox 内に存在しないため java が起動できず採用しなかった。
  stdenvNoCC.mkDerivation {
    pname = "elasticsearch-analysis-sudachi";
    version = "${pluginVersion}-es-${esVersion}";

    src = fetchFromGitHub {
      owner = "WorksApplications";
      repo = "elasticsearch-sudachi";
      # 8.18-8.19 系をサポートするブランチのタグ。
      # cf. https://github.com/WorksApplications/elasticsearch-sudachi/blob/v3.6.0-es-8.18-plus/README.md
      rev = "v${pluginVersion}-es-8.18-plus";
      hash = "sha256-hPmHPZjSS+uHxJyLACWAMUkbp4j3fDst+dsUHi7wuc4=";
    };

    nativeBuildInputs = [
      git
      unzip
      openjdk17
    ];

    buildPhase = ''
      runHook preBuild

      export JAVA_HOME=${openjdk17}
      export HOME=$PWD/.home
      export GRADLE_USER_HOME=$PWD/.gradle-home
      mkdir -p "$HOME" "$GRADLE_USER_HOME"

      # spotless の ratchetFrom がタスク生成 (configuration) 時に git repo と
      # origin/<branch> ref の存在を要求するため (Dockerfile は git clone した
      # ソースでビルドするため .git がある)、fetchzip したソース上に最小の
      # git repo を用意する。ref を HEAD と同じ commit に向ければ distZip の
      # 実行に支障はない (spotless のタスク自体は実行しない)。
      git init
      git config user.email builder@localhost
      git config user.name builder
      git add -A
      git commit -q -m "build for es:${esVersion}"
      git update-ref refs/remotes/origin/es-8.18-plus HEAD

      # gradle の archive タスク (jar / zip) はデフォルトではエントリの
      # mtime にビルド時刻を埋め込むため、そのままだとビルドのたびにバイト列
      # が変わってしまい FOD の outputHash が安定しない。タイムスタンプを
      # 固定値にし、エントリ順序を入力順でなくソート済みにする。
      cat > init.gradle <<'EOF'
      import org.gradle.api.tasks.bundling.AbstractArchiveTask

      allprojects {
        tasks.withType(AbstractArchiveTask).configureEach {
          preserveFileTimestamps = false
          reproducibleFileOrder = true
        }
      }
      EOF

      # distZip は配布 zip を作るタスクのみ実行する。`build` ターゲットだと
      # spotlessCheck (ratchetFrom が git の origin を参照するため、fetchzip
      # したソースでは失敗する) も走ってしまう。
      chmod +x ./gradlew
      ./gradlew -PengineVersion=es:${esVersion} distZip --no-daemon \
        --init-script init.gradle

      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall

      # services.elasticsearch の plugins option は、各パッケージが
      # plugins/<plugin-name>/ という layout を持つことを期待する
      # (nixpkgs の elasticsearchPlugins と同じ規約)。
      mkdir -p $out/plugins/analysis-sudachi
      unzip "build/distributions/elasticsearch-${esVersion}-analysis-sudachi-${pluginVersion}.zip" \
        -d $out/plugins/analysis-sudachi

      runHook postInstall
    '';

    outputHashMode = "recursive";
    outputHashAlgo = "sha256";
    outputHash = "sha256-AJM5atsKWIymznmKp13EixInhzjiBeUf+7OBlxVQlTM=";

    meta = {
      description = "Japanese (Sudachi) analysis plugin for Elasticsearch";
      homepage = "https://github.com/WorksApplications/elasticsearch-sudachi";
      license = lib.licenses.asl20;
      platforms = lib.platforms.unix;
    };
  }
