#!/bin/sh
# Stage Sources/OpenSwiftUI_SPI of an OpenSwiftUI checkout and apply spi-patches/ to the copy.
#
#   stage-spi.sh <OpenSwiftUI checkout> <staging dir>
#
# The header changes in spi-patches/ are only true for Darling's SDK, so they are applied to a copy, and the build is
# pointed at <staging dir>/Sources/OpenSwiftUI_SPI instead of the checkout.
set -eu

[ $# -eq 2 ] || { echo "usage: $0 <OpenSwiftUI checkout> <staging dir>" >&2; exit 2; }
repo=$1
dst=$2
here=$(cd "$(dirname "$0")" && pwd)

rm -rf "$dst/Sources/OpenSwiftUI_SPI"
mkdir -p "$dst/Sources"

# A patch that half-applies would otherwise leave a tree that still compiles, against headers nobody chose. Take the whole
# staged copy away with it.
trap 'st=$?; [ $st -eq 0 ] || rm -rf "$dst/Sources/OpenSwiftUI_SPI"; exit $st' EXIT

cp -a "$repo/Sources/OpenSwiftUI_SPI" "$dst/Sources/"

n=0
for p in "$here"/spi-patches/*.patch; do
	# -F0: no fuzz, so a patch whose context has drifted fails here instead of applying somewhere plausible and wrong.
	patch -p1 -F0 -d "$dst" --no-backup-if-mismatch < "$p"
	n=$((n + 1))
done
echo "staged OpenSwiftUI_SPI -> $dst/Sources/OpenSwiftUI_SPI, applied $n patch(es)"
