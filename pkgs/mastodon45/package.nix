{callPackage, ...}:
callPackage ../mastodon/package.nix {
  sourceDir = ./.;
  # 4.5 builds its service worker in a separate VitePWA step that is not
  # covered by rollup-plugin-gzip, so public/packs/sw.js.gz has to be created
  # by hand (4.6+ compresses sw.js in the main build instead).
  gzipServiceWorker = true;
}
