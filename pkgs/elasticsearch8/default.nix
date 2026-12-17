{callPackage}: let
  server = callPackage ./server.nix {};
in {
  # Elasticsearch 8.19.26 + analysis-sudachi (日本語形態素解析) の一式。
  # NixOS の services.elasticsearch と組み合わせて使う。
  elasticsearch8 = server;

  # services.elasticsearch の plugins option に渡す各プラグイン。layout は
  # nixpkgs の elasticsearchPlugins と同じ $out/plugins/<name>/ 規約。
  elasticsearch8-plugins = {
    recurseForDerivations = true;
    analysis-sudachi = callPackage ./analysis-sudachi.nix {};
    analysis-icu = callPackage ./analysis-icu.nix {};
  };

  # sudachi の辞書 (system_core.dic) と設定ファイル (sudachi.json, char.def)。
  # deploy 側の systemd preStart が ES の config/sudachi/ にコピーする。
  elasticsearch8-sudachi-dictionary = callPackage ./sudachi-dictionary.nix {};

  # サーバー本体の tarball (fetchurl FOD)。本体は meta.license が非 free の
  # ため ci.nix の対象外だが、これを attr として公開しておくことで CI が
  # tarball 自体はビルド (ダウンロード) して cachix に置いてくれる。
  elasticsearch8-src = server.passthru.src;
}
