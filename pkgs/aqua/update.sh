#!/usr/bin/env nix-shell
#!nix-shell -i bash -p git nix-update

set -euo pipefail

package_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

# The releases.atom feed nix-update reads by default drops the prerelease
# flag, so aqua's -lock.N prereleases would pass as the latest release.
# The Releases API carries the flag and lets nix-update skip them.
cd "$(git -C "$package_dir" rev-parse --show-toplevel)"
nix-update --use-github-releases aqua
