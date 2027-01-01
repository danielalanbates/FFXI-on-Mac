#!/bin/zsh
# vanacore-install.sh — download and verify CatsAndBoats/VanaCore (GPL-3.0-or-later) on demand.
#
#   ./scripts/vanacore-install.sh <destination-dir>
#
# Never bundled in FFXI-on-Mac.app: downloaded from upstream GitHub Releases and verified against
# pinned SHA-256 hashes (VanaCore-core-sha256.json). Preserves existing vanacore*.ini, addons/,
# and logs/ when updating in place. HXI_VANACORE_* overrides are for offline tests.
#
# Copyright (c) 2026 Daniel Bates / Bates LLC. All rights reserved.
# https://batesai.org · help@batesai.org
set -euo pipefail

say() { print -r -- "==> $*"; }
die() { print -u2 -r -- "!! $*"; exit 1; }

DEST="${1:-}"
[[ -n "$DEST" ]] || die "usage: ${0:t} <destination-dir>"

TAG="${HXI_VANACORE_TAG:-v0.9.94}"
URL="${HXI_VANACORE_URL:-https://github.com/CatsAndBoats/VanaCore/releases/download/${TAG}/VanaCore-${TAG#v}.zip}"
EXE_SHA256="${HXI_VANACORE_EXE_SHA256:-A6F094E77C3032857F9B766C38CFC81D2E2703B3B5625E06531EBCF6B06C9089}"
CORE_SHA256="${HXI_VANACORE_CORE_SHA256:-E445CE8695E74A14C8678521428E76120BB93A1D01875CF7412CA53BEB154620}"

sha256_upper() {
  /usr/bin/shasum -a 256 "$1" | /usr/bin/awk '{ print toupper($1) }'
}

TMP="$(/usr/bin/mktemp -d "${TMPDIR:-/tmp}/vanacore-install.XXXXXX")"
trap '/bin/rm -rf "$TMP"' EXIT

ZIP="$TMP/vanacore.zip"
UNPACK="$TMP/unpack"
/bin/mkdir -p "$UNPACK"

say "downloading VanaCore ${TAG}"
if [[ "$URL" == file://* ]]; then
  /bin/cp "${URL#file://}" "$ZIP"
else
  /usr/bin/curl -fsSL --retry 3 --retry-delay 2 "$URL" -o "$ZIP" \
    || die "failed to download VanaCore ${TAG}"
fi

say "extracting VanaCore ${TAG}"
/usr/bin/ditto -x -k "$ZIP" "$UNPACK" || die "failed to extract VanaCore archive"

SRC=""
if [[ -f "$UNPACK/VanaCore.exe" && -f "$UNPACK/VanaCore.Core.dll" ]]; then
  SRC="$UNPACK"
elif [[ -f "$UNPACK/VanaCore/VanaCore.exe" && -f "$UNPACK/VanaCore/VanaCore.Core.dll" ]]; then
  SRC="$UNPACK/VanaCore"
else
  die "archive did not contain VanaCore.exe and VanaCore.Core.dll"
fi

GOT_EXE="$(sha256_upper "$SRC/VanaCore.exe")"
GOT_CORE="$(sha256_upper "$SRC/VanaCore.Core.dll")"
[[ "$GOT_EXE" == "${EXE_SHA256:u}" ]] || die "VanaCore.exe SHA-256 mismatch (got $GOT_EXE)"
[[ "$GOT_CORE" == "${CORE_SHA256:u}" ]] || die "VanaCore.Core.dll SHA-256 mismatch (got $GOT_CORE)"

/bin/mkdir -p "$DEST"
/bin/chmod 700 "$DEST"

# Copy runtime files without overwriting user INIs, logs, or custom addons.
for item in "$SRC"/*; do
  name="${item:t}"
  case "$name" in
    vanacore*.ini|logs) continue ;;
    addons)
      /bin/mkdir -p "$DEST/addons"
      /usr/bin/rsync -a --ignore-existing "$item/" "$DEST/addons/"
      ;;
    *)
      /bin/rm -rf "$DEST/$name"
      /bin/cp -R "$item" "$DEST/$name"
      ;;
  esac
done

say "installed VanaCore ${TAG} into $DEST"
