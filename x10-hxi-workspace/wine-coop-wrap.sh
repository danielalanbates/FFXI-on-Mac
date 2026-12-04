#!/bin/zsh
# bench WINE shim: run wine through x87sidecar cooperative mode (patched CX-26.3 wine).
exec /Volumes/Games/FFXI/x87sidecar-coop --cooperative /Volumes/Games/FFXI/wine-coop/wine/bin/wine "$@"
