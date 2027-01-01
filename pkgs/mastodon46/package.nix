{callPackage, ...}:
callPackage ../mastodon/package.nix {
  sourceDir = ./.;
}
