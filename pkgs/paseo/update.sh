#!/usr/bin/env nix-shell
#!nix-shell -i bash -p git nix-update

set -euo pipefail

package_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

cd "$(git -C "$package_dir" rev-parse --show-toplevel)"
nix-update paseo --src-only
if git diff --quiet -- pkgs/paseo/package.nix; then
  exit 0
fi
nix-update paseo --no-src --version skip --override-filename pkgs/paseo/npm-deps.hash
