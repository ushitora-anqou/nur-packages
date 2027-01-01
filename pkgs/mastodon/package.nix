# Mastodon built from the ushitora-anqou/mastodon fork (see
# pkgs/mastodon45/source.nix and pkgs/mastodon46/source.nix for the pinned tags
# and the patches).
#
# This file is the version-independent builder. package.nix is taken from
# nixpkgs (pkgs/by-name/ma/mastodon/package.nix) with these changes:
# - `nixosTests` and `passthru` are dropped: the version is pinned by hand and
#   the package has no update script on purpose
# - the sources are passed in per version (`sourceDir`) so that mastodon45 and
#   mastodon46 can coexist in the same package set
# - the sw.js gzip step is optional (`gzipServiceWorker`): 4.5 builds its
#   service worker in a separate VitePWA step that is not covered by
#   rollup-plugin-gzip, so public/packs/sw.js.gz has to be created by hand to
#   keep the public/sw.js.gz symlink valid. 4.6 builds sw.js as a regular
#   Vite entry point, which rollup-plugin-gzip already compresses.
{
  lib,
  stdenv,
  nodejs-slim_24,
  bundlerEnv,
  yarn-berry_4,
  callPackage,
  ruby_3_4,
  writeShellScript,
  brotli,
  python3,
  # Allow building a fork or custom version of Mastodon:
  pname ? "mastodon",
  # Directory holding source.nix, gemset.nix and missing-hashes.json
  sourceDir ? ./.,
  version ? srcOverride.version,
  patches ? [],
  # src is a package
  srcOverride ? callPackage (sourceDir + "/source.nix") {inherit patches;},
  gemset ? sourceDir + "/gemset.nix",
  yarnHash ? srcOverride.yarnHash,
  yarnMissingHashes ? srcOverride.yarnMissingHashes,
  gzipServiceWorker ? false,
}: let
  nodejs-slim = nodejs-slim_24;
  ruby = ruby_3_4;
  yarn-berry = yarn-berry_4.override {nodejs = nodejs-slim;};
in
  stdenv.mkDerivation rec {
    inherit pname version;

    __structuredAttrs = true;
    strictDeps = true;

    src = srcOverride;

    mastodonGems = bundlerEnv {
      name = "${pname}-gems-${version}";
      inherit version gemset ruby;
      gemdir = src;
    };

    mastodonModules = stdenv.mkDerivation (finalAttrs: {
      pname = "${pname}-modules";
      inherit src version;

      missingHashes = yarnMissingHashes;
      yarnOfflineCache = yarn-berry.fetchYarnBerryDeps {
        inherit src;
        hash = yarnHash;
        missingHashes = yarnMissingHashes;
      };

      nativeBuildInputs = [
        nodejs-slim
        yarn-berry
        yarn-berry.yarnBerryConfigHook
        mastodonGems
        mastodonGems.wrappedRuby
        brotli
        python3
      ];

      RAILS_ENV = "production";
      NODE_ENV = "production";

      buildPhase = ''
        runHook preBuild

        export SECRET_KEY_BASE_DUMMY=1

        patchShebangs bin

        bundle exec rails assets:precompile

        # Install packages for streaming server while remove others
        rm -rf node_modules/*
        yarn workspaces focus --production @mastodon/streaming
        rm -rf node_modules/.cache

        # Remove workspace "package" as it contains broken symlinks
        # See https://github.com/NixOS/nixpkgs/issues/380366
        rm -rf node_modules/@mastodon

        # Remove execute permissions
        find public/assets -type f ! -perm 0555 \
          -exec chmod 0444 {} ';'

        # Create missing static gzip and brotli files
        find public/assets -type f -regextype posix-extended -iregex '.*\.(css|html|js|json|svg)' \
          -exec gzip --best --keep --force {} ';' \
          -exec brotli --best --keep {} ';'
        ${lib.optionalString gzipServiceWorker ''
          # This release still has a service worker; newer nixpkgs' package.nix
          # dropped this line because later releases no longer ship it.
          gzip --best --keep public/packs/sw.js
        ''}
        find public/packs -type f -regextype posix-extended -iregex '.*\.(css|js|json|svg)' \
          -exec brotli --best --keep {} ';'

        runHook postBuild
      '';

      installPhase = ''
        runHook preInstall

        mkdir -p $out/public
        cp -r node_modules $out/node_modules
        cp -r public/assets $out/public
        cp -r public/packs $out/public

        runHook postInstall
      '';
    });

    propagatedBuildInputs = [mastodonGems.wrappedRuby];
    nativeBuildInputs = [brotli];
    buildInputs = [
      mastodonGems
      nodejs-slim
    ];

    buildPhase = ''
      runHook preBuild

      ln -s $mastodonModules/node_modules node_modules
      ln -s $mastodonModules/public/assets public/assets
      ln -s $mastodonModules/public/packs public/packs

      patchShebangs bin/
      for b in $(ls $mastodonGems/bin/)
      do
        if [ ! -f bin/$b ]; then
          ln -s $mastodonGems/bin/$b bin/$b
        fi
      done

      # Remove execute permissions
      find public/emoji -type f ! -perm 0555 \
        -exec chmod 0444 {} ';'
      find public -maxdepth 1 -type f ! -perm 0555 \
        -exec chmod 0444 {} ';'

      # Create missing static gzip and brotli files
      find public -maxdepth 1 -type f -regextype posix-extended -iregex '.*\.(js|txt)' \
        -exec gzip --best --keep --force {} ';' \
        -exec brotli --best --keep {} ';'
      find public/emoji -type f -name '*.svg' \
        -exec gzip --best --keep --force {} ';' \
        -exec brotli --best --keep {} ';'
      ln -s assets/500.html.gz public/500.html.gz
      ln -s assets/500.html.br public/500.html.br
      ln -s packs/sw.js.gz public/sw.js.gz
      ln -s packs/sw.js.br public/sw.js.br

      rm -rf log
      ln -s /var/log/mastodon log
      ln -s /tmp tmp

      runHook postBuild
    '';

    installPhase = let
      run-streaming = writeShellScript "run-streaming.sh" ''
        # NixOS helper script to consistently use the same NodeJS version the package was built with.
        ${nodejs-slim}/bin/node ./streaming
      '';
    in ''
      runHook preInstall

      mkdir -p $out
      mv .{env*,ruby*} $out/
      mv * $out/
      ln -s ${run-streaming} $out/run-streaming.sh

      runHook postInstall
    '';

    meta = {
      description = "Self-hosted, globally interconnected microblogging software based on ActivityPub";
      homepage = "https://joinmastodon.org";
      license = lib.licenses.agpl3Plus;
      platforms = [
        "x86_64-linux"
        "i686-linux"
        "aarch64-linux"
      ];
    };
  }
