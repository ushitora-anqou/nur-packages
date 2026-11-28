#!/usr/bin/env nix-shell
#!nix-shell -i bash -p git nix-update

set -euo pipefail

package_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

# karukan upstream rarely tags releases, so track the tip of the default
# branch instead of release tags: --version=branch pins src to the latest
# commit and rewrites version to <last-release>-unstable-<commit-date>,
# refreshing hash/cargoHash. When the pinned commit is unchanged,
# nix-update detects the no-op and skips the expensive hash rebuilds.
cd "$(git -C "$package_dir" rev-parse --show-toplevel)"
nix-update karukan --version=branch
