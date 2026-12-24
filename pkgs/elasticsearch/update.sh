#!/usr/bin/env nix-shell
#!nix-shell -i bash -p coreutils curl gnused jq xxd nix

# Update `elasticsearch` and the Elasticsearch plugins to the latest 8.x release.
# The tarball hashes come from the `.sha512` files Elastic publishes; plugin
# hashes are sha256 in plugins.nix, so the archives are hashed locally.

set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"
pkgFile=package.nix
pluginsFile=plugins.nix

oldVersion=$(sed -n 's/^ *version = "\(.*\)";$/\1/p' "$pkgFile")
newVersion=$(curl -sfL ${GITHUB_TOKEN:+-H "Authorization: Bearer $GITHUB_TOKEN"} \
  "https://api.github.com/repos/elastic/elasticsearch/releases?per_page=100" |
  jq -r '.[] | select(.prerelease | not) | .tag_name | ltrimstr("v") | select(startswith("8."))' |
  sort -V | tail -n1)

if [[ -z "$oldVersion" || -z "$newVersion" ]]; then
  echo "failed to determine versions (old=$oldVersion new=$newVersion)" >&2
  exit 1
fi

if [[ "$oldVersion" == "$newVersion" ]]; then
  echo "elasticsearch is up to date: $oldVersion"
  exit 0
fi

if ! curl -sfIL -o /dev/null \
  "https://repo.maven.apache.org/maven2/org/elasticsearch/elasticsearch/$newVersion/elasticsearch-$newVersion.pom"; then
  echo "elasticsearch $newVersion is not on Maven Central yet; skipping update" >&2
  exit 0
fi

backupDir=$(mktemp -d)
restore() {
  cp "$backupDir/package.nix" "$backupDir/plugins.nix" .
}
trap 'rm -rf "$backupDir"' EXIT
trap restore ERR
cp "$pkgFile" "$pluginsFile" "$backupDir/"

sri() {
  curl -sfL "$1.sha512" | cut -d' ' -f1 | xxd -r -p | base64 -w0 | sed 's/^/sha512-/'
}

pluginSRI() {
  curl -sfL "$1" | sha256sum | cut -d' ' -f1 | xxd -r -p | base64 -w0 | sed 's/^/sha256-/'
}

replaceHash() {
  local hashFn=$1 file=$2 oldUrl=$3 newUrl=$4 old new
  old=$("$hashFn" "$oldUrl")
  new=$("$hashFn" "$newUrl")
  sed -i "s|$old|$new|" "$file"
}

base=https://artifacts.elastic.co/downloads/elasticsearch
for platform in linux-x86_64 linux-aarch64 darwin-aarch64; do
  replaceHash sri "$pkgFile" \
    "$base/elasticsearch-$oldVersion-$platform.tar.gz" \
    "$base/elasticsearch-$newVersion-$platform.tar.gz"
done

pluginBase=https://artifacts.elastic.co/downloads/elasticsearch-plugins
for plugin in analysis-icu; do
  replaceHash pluginSRI "$pluginsFile" \
    "$pluginBase/$plugin/$plugin-$oldVersion.zip" \
    "$pluginBase/$plugin/$plugin-$newVersion.zip"
done

sed -i "s|\"$oldVersion\"|\"$newVersion\"|" "$pkgFile" "$pluginsFile"

depsScript=$(nix-build --no-out-link ../../default.nix -A elasticsearchPlugins.analysis-sudachi.mitmCache.updateScript)
"$depsScript"
