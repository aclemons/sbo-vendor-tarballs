#!/bin/bash
#
# This script is used to make a reproducible tarball of vendored cabal
# dependencies for a slackbuilds.org script.
#
# The vendor tarball has:
#   _cabal_deps/NAME-VER.tar.gz           hackage tarballs
#   _cabal_deps/revisions/NAME-VER.cabal  revision for packages that have been revised
#   _cabal_deps/manifest                  NAME-VER[_REV]
#   _cabal_deps/SHA256SUMS                hashes from hackage index
#   cabal.project.freeze                  output of solver (versions and flags)
#
# If you use any solver arguments, you'll need to match them in the slackbuild. For example,
# pandoc uses: --constraint='pandoc +embed_data_files'

set -e
set -o pipefail

if [ $# -lt 4 ]; then
  printf "Usage: %s <pkg> <version> <tarball-url> <index-state> [solver-args...]\n" "$0" >&2
  exit 1
fi

PKG="$1"
VERSION="$2"
URL="$3"
INDEX_STATE="$4"

shift 4

CWD="$(dirname "$(readlink -f "$0")")"

OUTDIR="$(realpath "${OUTDIR:-$PWD}")"
OUT="$OUTDIR/$PKG-$VERSION-vendor.tar.gz"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

export CABAL_DIR="$WORK/cabal-home"
mkdir -p "$CABAL_DIR" "$WORK/src" "$WORK/vendor/_cabal_deps"

printf "repository hackage.haskell.org\n  url: https://hackage.haskell.org/\n" > "$CABAL_DIR/config"

curl -fsSL -o "$WORK/src.tar.gz" "$URL"
tar -xf "$WORK/src.tar.gz" -C "$WORK/src" --strip-components=1

cd "$WORK/src"

cabal update "hackage.haskell.org,$INDEX_STATE"

SOLVER_ARGS=(--index-state="$INDEX_STATE" --disable-tests --disable-benchmarks "$@")

cabal freeze "${SOLVER_ARGS[@]}"
cabal build --dry-run "${SOLVER_ARGS[@]}" all

grep -v -E '^(active-repositories|index-state):' cabal.project.freeze > "$WORK/vendor/cabal.project.freeze"

python3 -I "$CWD/cabal-vendor-manifest.py" \
  dist-newstyle/cache/plan.json \
  "$CABAL_DIR/packages/hackage.haskell.org/01-index.tar" \
  "$INDEX_STATE" \
  "$WORK/vendor/_cabal_deps"

cd "$WORK/vendor/_cabal_deps"

while read -r dep; do
  dep="${dep%_*}"
  curl -fsSL -o "$dep.tar.gz" "https://hackage.haskell.org/package/$dep/$dep.tar.gz"
done < manifest

# verify what we got from the CDN matches before we build the vendor tarball
sha256sum -c --quiet SHA256SUMS

tar -C "$WORK/vendor" --sort=name --mtime="UTC 1970-01-01" --owner=0 --group=0 --numeric-owner -cf - _cabal_deps cabal.project.freeze | gzip -n > "$OUT"

printf "Wrote %s\n" "$OUT"
printf "MD5SUM:  %s\n" "$(md5sum "$OUT" | cut -d" " -f1)"
printf "Index:   %s\n" "$INDEX_STATE"
printf "Deps:    %s\n" "$(wc -l < manifest)"
printf "Cabal:   %s\n" "$(cabal --numeric-version)"
printf "GHC:     %s\n" "$(ghc --numeric-version)"
