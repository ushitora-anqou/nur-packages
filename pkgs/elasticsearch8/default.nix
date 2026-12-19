{callPackage}: let
  server = callPackage ./server.nix {};
in {
  # Elasticsearch 8.19 (8.x) + analysis-sudachi (日本語形態素解析) の一式。
  # NixOS の services.elasticsearch と組み合わせて使う。server.nix /
  # elasticsearch-env.patch / update.sh は上流の nixpkgs PR
  # https://github.com/NixOS/nixpkgs/pull/525946 (pkgs/by-name/el/elasticsearch8)
  # から持ってきたもので、マージされたら上流に置き換える。
  elasticsearch8 = server;

  # services.elasticsearch の plugins option に渡す各プラグイン。layout は
  # nixpkgs の elasticsearchPlugins と同じ $out/plugins/<name>/ 規約。
  elasticsearch8-plugins = {
    recurseForDerivations = true;
    analysis-sudachi = callPackage ./analysis-sudachi.nix {};
    analysis-icu = callPackage ./analysis-icu.nix {};
  };

  # sudachi の辞書 (system_core.dic) と設定ファイル (sudachi.json, char.def)。
  # 使う側の systemd preStart が ES の config/sudachi/ にコピーする。
  elasticsearch8-sudachi-dictionary = callPackage ./sudachi-dictionary.nix {};
}
