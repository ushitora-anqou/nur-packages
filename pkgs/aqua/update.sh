#!/usr/bin/env nix-shell
#!nix-shell -i bash -p curl git nix-update

set -euo pipefail

package_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$(git -C "$package_dir" rev-parse --show-toplevel)"

# The releases.atom feed nix-update reads by default drops the prerelease
# flag, so aqua's -lock.N prereleases would pass as the latest release.
# The Releases API carries the flag and lets nix-update skip them.

# Releases whose go.mod wants a newer Go than any channel we build against
# ships cannot build; wait for the channels instead of leaving the update
# half-applied.
latest_tag="$(curl -fsSL -o /dev/null -w '%{url_effective}' https://github.com/aquaproj/aqua/releases/latest | sed 's|.*/||')"
required_go="$(curl -fsSL "https://raw.githubusercontent.com/aquaproj/aqua/${latest_tag}/go.mod" | awk '$1 == "go" { print $2; exit }')"
channels="$(grep -oE 'archive/refs/heads/[^ ]+\.tar\.gz' .github/workflows/build.yml | sed -E 's|archive/refs/heads/||; s|\.tar\.gz$||')"
available_go="$(
  for channel in $channels; do
    curl -fsSL "https://raw.githubusercontent.com/NixOS/nixpkgs/${channel}/pkgs/development/compilers/go/1.27.nix" |
      sed -nE 's/^ *version = "([0-9.]+)";.*/\1/p' | head -n1
  done | sort -V | head -n1
)"

if [ -z "$required_go" ] || [ -z "$available_go" ]; then
  echo "Failed to determine Go versions: required=${required_go}, available=${available_go}" >&2
  exit 1
fi

if [ "$(printf '%s\n%s\n' "$available_go" "$required_go" | sort -V | tail -n1)" != "$available_go" ]; then
  echo "Skipping ${latest_tag}: requires go >= ${required_go}, oldest channel has go ${available_go}"
  exit 0
fi

nix-update --use-github-releases aqua
