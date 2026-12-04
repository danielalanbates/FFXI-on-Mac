#!/bin/zsh
# Install a d3d8.dll into every path the game can load it from, mirroring install-d3d9.sh.
# Missing one silently tests the old build. system32 is included as well as syswow64: this is a
# new-wow64 prefix, and the 32-bit client resolves out of both depending on the loader path.
set -e
SRC="${1:?usage: install-d3d8.sh <d3d8.dll>}"
P="/Users/daniel/Games/HorizonXI/siku.app/Contents/SharedSupport/prefix10"
for d in \
  "$P/drive_c/HorizonXI" \
  "$P/drive_c/HorizonXI/bootloader" \
  "/Users/daniel/Games/HorizonXI/SquareEnix/FINAL FANTASY XI" \
  "/Users/daniel/Games/HorizonXI/SquareEnix/PlayOnlineViewer" \
  "$P/drive_c/windows/syswow64" \
  "$P/drive_c/windows/system32"
do
  [[ -d "$d" ]] && cp -f "$SRC" "$d/d3d8.dll" && echo "  -> $d"
done
md5 -q "$SRC"
