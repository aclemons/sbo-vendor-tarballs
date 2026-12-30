#!/bin/bash
#
# This script is used to make a reproducible tarball of vendored go
# dependencies for a slackbuilds.org script.

set -e
set -o pipefail

if [ $# -ne 3 ]; then
  printf "Usage: %s <pkg> <version> <tarball-url>\n" "$0" >&2
  exit 1
fi

PKG="$1"
VERSION="$2"
URL="$3"

OUTDIR=$(realpath "${OUTDIR:-$PWD}")
OUT="$OUTDIR/$PKG-$VERSION-vendor.tar.gz"

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

curl -fsSL -o "$WORK/src.tar.gz" "$URL"

mkdir "$WORK/src"
tar -xf "$WORK/src.tar.gz" -C "$WORK/src" --strip-components=1

cd "$WORK/src"

GOTOOLCHAIN=local GOFLAGS="" go mod vendor

tar --sort=name --mtime="UTC 1970-01-01" --owner=0 --group=0 --numeric-owner -cf - vendor | gzip -n > "$OUT"

printf "Wrote %s\n" "$OUT"
printf "MD5SUM:  %s\n" "$(md5sum "$OUT" | cut -d" " -f1)"
printf "Go:   %s\n" "$(GOTOOLCHAIN=local go version)"
