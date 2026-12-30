# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

A personal NUR (Nix User Repository): packages, Home Manager/NixOS modules, and overlays, exposed both as a classic NUR repo (`default.nix` + `ci.nix`) and as a flake (`flake.nix`).

## Commands

- Format (alejandra): `make fmt` or `nix fmt .` (check only: `nix fmt . -- --check`)
- Build everything CI builds: `make build` (runs `nix-build-uncached ci.nix -A cacheOutputs`); `make all` = fmt + build
- Build a single package: `nix-build -A <name>` or `nix build .#<name>`
- `command-code` is unfree, so building it requires allowing unfree: `NIXPKGS_ALLOW_UNFREE=1 nix-build -A command-code` (for the flake: `NIXPKGS_ALLOW_UNFREE=1 nix build --impure .#command-code`)
- Update a package: `nix-update --use-update-script <attr>` — it execs the package's `passthru.updateScript` (a command string running `pkgs/<name>/update.sh`) via the `maintainers/scripts/update.nix` harness with `UPDATE_NIX_*` set. `command-code` bumps to the npm version; `karukan` tracks upstream's default-branch tip via `--version=branch` (version becomes `<last-release>-unstable-<commit-date>`); `aqua` bumps to the latest GitHub release, skipping prereleases (so `-lock.N` builds are not picked). CI discovers every package with a `passthru.updateScript` and updates them daily — adding a package to the daily update only needs the passthru entry.

## Architecture

Adding a package means registering it in several places; the pieces are wired as follows:

- `default.nix` — the root attrset: one `pkgs.callPackage ./pkgs/<name> {}` per package, plus the special attributes `lib`, `overlays`, `nixosModules`, `homeModules`. It takes `pkgs ? import <nixpkgs> {}` as its argument; package expressions must receive `pkgs` via `callPackage` and never import `<nixpkgs>` themselves.
- `ci.nix` — defines what CI builds. It flattens `default.nix` (recursing into `recurseForDerivations` attrsets) and filters by metadata:
  - `meta.broken = true` → excluded (broken packages MUST be marked or CI fails)
  - unfree licenses (`license.free == false`) → excluded, so `command-code` is never built by CI
  - `preferLocalBuild` → built but not cached
- `overlay.nix` — exposes the same attrset (minus reserved names) as a nixpkgs overlay; the flake's `modules.nixos.default` applies it.
- `flake.nix` — `legacyPackages.<system>` = `default.nix`; `packages` = its derivation-only subset; re-exports `nixosModules`/`homeModules`; `formatter` = alejandra.
- Modules: `hm-modules/` (Home Manager, exported as `homeModules`) and `nixos-modules/` (NixOS, exported as `nixosModules`). The `claude-auto-retry` module defaults its `package` option to `pkgs.callPackage ../pkgs/claude-auto-retry {}` — modules reference packages by relative path, so renamed packages must update these too.
- CI (`.github/workflows/`):
  - `build.yml`: evaluation check + build of `ci.nix -A cacheOutputs` against three nixpkgs branches (nixpkgs-unstable, nixos-unstable, nixos-26.05), pushed to the cachix cache `waq`; on failure a Discord webhook is notified via the `DISCORD_WEBHOOK_URL` secret
  - `update-pkgs.yml`: daily `nix-update --use-update-script` run over every package with `passthru.updateScript` (discovered dynamically from `default.nix`), pushed to the `ci-workflow-update-pkgs` branch and opened as a PR ("Update pkgs") instead of committing to main; a partial failure still opens the PR with the successful updates while failing the job, and a failed run notifies the same Discord webhook

## Notes on specific packages

- `command-code`: upstream tarball ships a broken lockfile; `postPatch` overwrites it with the vendored `package.json`/`package-lock.json` in the package dir. Version bumps go through `update.sh`, which regenerates both — don't edit them by hand.
- `karukan`: two-output (`out` = fcitx5 addon, `cli` = workspace binaries) Rust + CMake hybrid build. The `KARUKAN_NATIVE=OFF` cmake flag, `postPatch`, and custom phases exist so that the CMake-triggered `cargo build` resolves the exact same units as the manual one (and builds no `-C target-cpu=native` code, which would not be reproducible); read the comments in `pkgs/karukan/default.nix` before touching the build phases.
- `grim`: upstream v1.5.0 plus a backported patch (`0001-render-make-transformations-in-geometry-space.patch`) fixing fractional-scaling blurriness.
- `siano`: rebuilds the in-tree Siano DVB driver with four out-of-tree patches. It is the only package built with `pkgs.linuxPackages.callPackage` rather than `pkgs.callPackage`, because it needs the kernel of the package set. `overlays/siano.nix` hooks it into every `linuxPackages` via `kernelPackagesExtensions`, and `nixos-modules/siano.nix` applies that overlay and adds the result to `boot.extraModulePackages` (the modules shadow the stock ones by name).
- `aqua`: pinned to `go_1_27` via `buildGoModule.override` — upstream's go.mod requires go >= 1.27.3 while some nixpkgs channels still default to go 1.26; without the pin the vendorHash rebuild in the update script fails (`GOTOOLCHAIN=local` forbids auto-download).
- `mastodon`: built from the ushitora-anqou/mastodon fork at the tag pinned in `pkgs/mastodon/source.nix`. It has no `passthru.updateScript` on purpose (the daily update must not bump it), so the tag is bumped by hand. `package.nix` is nixpkgs 26.11's; `gemset.nix` and `missing-hashes.json` are the ones nixpkgs had for upstream 4.5.11 (nixpkgs commit 30af2c2b67ac), reused because the fork keeps Gemfile.lock and yarn.lock identical to the upstream version of the tag. To bump the tag: take the nixpkgs `package.nix` of the matching upstream version (if its build steps changed), regenerate `gemset.nix` with bundix and `missing-hashes.json` with `yarn-berry-fetcher missing-hashes`, then recompute both hashes in `source.nix` — `yarnHash` covers yarn.lock *after* `yarn-4.19-support.patch` is applied. That patch has to track the lockfile version that the current `yarn-berry_4` enforces in its `yarnConfigHook` (10 for 4.19.0), like nixpkgs' `yarn-4.14-support.patch` did for 4.14. Overrides the same-named nixpkgs package.
- `sidekiq-prometheus-exporter`: mirrors the official Docker image of v0.5.0 (same gem versions, same `config.ru`, same command line), so the metrics are named like the ones from `docker.io/strech/sidekiq-prometheus-exporter`. To bump: copy the gem versions from upstream's `docker/Dockerfile` at the new tag into `Gemfile`, run `bundle lock` and `bundix --lockfile=Gemfile.lock --gemfile=Gemfile`, refresh `config.ru` from `docker/config.ru`, and bump `version`.
- `paseo`: `pkgs/paseo/package.nix` is upstream's `nix/package.nix` with `src` pinned by hand to a `fetchFromGitHub` tag and a literal `version` (upstream reads both from its own checkout), and `npm-deps.hash` copied from upstream's `nix/npm-deps.hash` for the same lockfile. `nixos-modules/paseo.nix` is upstream's `nix/module.nix` with `package` defaulting to `pkgs.callPackage ../pkgs/paseo/package.nix {}` instead of `pkgs.paseo`. `passthru.updateScript` (`pkgs/paseo/update.sh`) runs `nix-update paseo --src-only` to bump `version` and the source `hash` from the latest stable GitHub release (nightly and beta releases are skipped), then `nix-update paseo --no-src --version skip --override-filename pkgs/paseo/npm-deps.hash` to refresh `npm-deps.hash`.
