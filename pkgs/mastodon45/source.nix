# Source of the Mastodon 4.5 package: the ushitora-anqou/mastodon fork at a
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
  version = "4.5.26.0";
in
  applyPatches {
    src = fetchFromGitHub {
      owner = "ushitora-anqou";
      repo = "mastodon";
      rev = "${version}";
      hash = "sha256-1Z4Og0g6OvtAM3IPGBDqCXfCqXiYwCYY7ky5wnPUpsA=";
      passthru = {
        inherit version;
        # Hash of the yarn offline cache. It covers yarn.lock *after* the patch
        # below is applied, so changing the patch means recomputing this.
        yarnHash = "sha256-3cczWs2C7YUpKuoE/EnFJEQNcjOWhp+jaLkmdJrQiMA=";
        yarnMissingHashes = ./missing-hashes.json;
      };
    };
    patches =
      patches
      ++ [
        # nixpkgs' yarn-berry 4.19.0 refuses lockfiles older than version 10 (its
        # yarnConfigHook throws on any lockfile migration rule), so the lockfile
        # metadata is bumped from 8 to 10 and the settings yarn's own migration
        # rules would have applied for an older lockfile are spelled out in
        # .yarnrc.yml (approvedGitRepositories, enableScripts, npmMinimalAgeGate).
        # This is the 4.19 counterpart of nixpkgs' yarn-4.14-support.patch
        # (8 -> 9) at commit 30af2c2b67ac.
        ./yarn-4.19-support.patch
      ];
  }
