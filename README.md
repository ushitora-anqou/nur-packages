# nur-packages

Although this repository is named "nur-packages", it is not part of [NUR](https://github.com/nix-community/NUR), nor are there any plans to submit it there.

## Sources

The following files are forked from external sources:

- `pkgs/command-code`
  - `default.nix`: https://github.com/NixOS/nixpkgs/pull/548781
- `pkgs/grim`
  - patch: https://gist.github.com/lo48576/c0e445246cdbbfcf42badd1663873c1f
  - `default.nix`: https://github.com/NixOS/nixpkgs/blob/55d85fbb35fcfae2e01c8fc6da1b65bb187850c9/pkgs/by-name/gr/grim/package.nix
- `pkgs/k3s`
  - https://github.com/NixOS/nixpkgs/tree/6f4f279a9d1de4a14473e1f08dc07ea5d2a24a5f/pkgs/applications/networking/cluster/k3s
  - https://github.com/NixOS/nixpkgs/pull/577556
- `pkgs/siano`
  - patches:
    - https://lore.kernel.org/linux-media/20261018054403.76055-1-ryotaro.banno@gmail.com/
    - https://lore.kernel.org/linux-media/20260830134011.8582-1-pengpeng@iscas.ac.cn/
    - https://lore.kernel.org/linux-media/20261007112257.1888-1-yogeshgaur.83@gmail.com/
    - https://lore.kernel.org/linux-media/09b616df-ea9f-4ea1-86be-ab600119f9ae@I-love.SAKURA.ne.jp/
- `pkgs/elasticsearch`
  - https://github.com/NixOS/nixpkgs/pull/525946
  - https://github.com/NixOS/nixpkgs/blob/27748b90c0047314fd8dd831b553d6c313ac44ea/pkgs/servers/search/elasticsearch/plugins.nix
- `pkgs/sudachidict`
  - https://github.com/NixOS/nixpkgs/tree/27748b90c0047314fd8dd831b553d6c313ac44ea/pkgs/by-name/su/sudachidict
- `pkgs/mastodon`
  - `package.nix`: https://github.com/NixOS/nixpkgs/blob/91b1927140d224c4979590510998f3f2b144ba91/pkgs/by-name/ma/mastodon/package.nix
  - `gemset.nix`, `missing-hashes.json` (and `yarn-4.14-support.patch`, the basis of `yarn-4.19-support.patch`): https://github.com/NixOS/nixpkgs/tree/30af2c2b67ac2778fc61195aa735fc5cc2e15ce0/pkgs/by-name/ma/mastodon
- `pkgs/sidekiq-prometheus-exporter`
  - `config.ru`: https://github.com/strech/sidekiq-prometheus-exporter/blob/v0.5.0/docker/config.ru
- `pkgs/paseo`, `nixos-modules/paseo.nix`: https://github.com/getpaseo/paseo
