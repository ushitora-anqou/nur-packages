# Source of the Mastodon package: the ushitora-anqou/mastodon fork at a pinned
# tag. The tag is bumped by hand (there is no update script).
#
# gemset.nix and missing-hashes.json are the ones nixpkgs had for upstream
# 4.5.11 (nixpkgs commit 30af2c2b67ac): the fork's Gemfile.lock and yarn.lock
# are identical to upstream v4.5.11, so they are reused as is. When bumping the
# tag, regenerate both (see CLAUDE.md).
{
  fetchFromGitHub,
  applyPatches,
  patches ? [],
}: let
  version = "4.5.11.0";
in
  applyPatches {
    src = fetchFromGitHub {
      owner = "ushitora-anqou";
      repo = "mastodon";
      rev = "${version}";
      hash = "sha256-ZQPM5tI8uhbpTJBUwMXWVP186nE61ds+GVMfUEAEb1I=";
      passthru = {
        inherit version;
        # Hash of the yarn offline cache. It covers yarn.lock *after* the patch
        # below is applied, so changing the patch means recomputing this.
        yarnHash = "sha256-Y2t6c/AGOEp9KavI7yCYClGu0BhKtU70vq6+cJoDE58=";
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
