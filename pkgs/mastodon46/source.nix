# Source of the Mastodon 4.6 package: the ushitora-anqou/mastodon fork at a
# pinned tag. The tag is bumped by hand (there is no update script).
#
# gemset.nix and missing-hashes.json are generated from the tag's Gemfile.lock
# and yarn.lock with bundix and `yarn-berry-fetcher missing-hashes` (see
# CLAUDE.md). When bumping the tag, regenerate both and recompute both hashes.
{
  fetchFromGitHub,
  applyPatches,
  patches ? [],
}: let
  version = "4.6.16.0";
in
  applyPatches {
    src = fetchFromGitHub {
      owner = "ushitora-anqou";
      repo = "mastodon";
      rev = "${version}";
      hash = "sha256-+9iofD53tlzRuhLR4itvAEYHOkc1LRECvMO3SRyUOUs=";
      passthru = {
        inherit version;
        # Hash of the yarn offline cache for the tag's yarn.lock. Unlike 4.5,
        # the lockfile is already version 10 (what yarn-berry_4 enforces), so
        # no lockfile patch is applied and this covers yarn.lock as shipped.
        yarnHash = "sha256-VlOG91ZuO+1UXTbtwIrYUbqHjmSfPSfLhrf4TxCJqJ0=";
        yarnMissingHashes = ./missing-hashes.json;
      };
    };
    patches = patches ++ [];
  }
