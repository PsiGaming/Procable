#!/bin/sh
# Builds Procable's release zip from a tag, with both addon folders side by side at the zip's root (WowUp installs
# both): Procable/ (the repo without plan/ and the other export-ignore files, see .gitattributes) and
# Procable_Debug/ (the debug companion, its own folder in the repo).
#   plan/tools/build-zip.sh <version>    (tag v<version> must exist; run from the repo root)
# Writes Procable-<version>-forever.zip into the current folder and prints its path.
set -eu
version="$1"
tag="v$version"
out="$(pwd)/Procable-$version-forever.zip"
tmp=$(mktemp -d)
git archive --format=tar --prefix=Procable/ "$tag" -- . ':(exclude)Procable_Debug' | tar -x -C "$tmp"
git archive --format=tar "$tag" Procable_Debug | tar -x -C "$tmp"
rm -f "$out"
(cd "$tmp" && zip -qr "$out" Procable Procable_Debug)
rm -rf "$tmp"
echo "$out"
