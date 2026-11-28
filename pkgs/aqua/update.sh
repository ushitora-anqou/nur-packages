#!/usr/bin/env nix-shell
#!nix-shell -i bash -p git nix-update

set -euo pipefail

package_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

# aqua tags stable GitHub releases (vX.Y.Z), so let nix-update find the
# latest one from the release feed on its own: it bumps version and
# refreshes hash/vendorHash. When already at the latest release,
# nix-update detects the no-op and skips the expensive hash rebuilds.
cd "$(git -C "$package_dir" rev-parse --show-toplevel)"
nix-update aqua
