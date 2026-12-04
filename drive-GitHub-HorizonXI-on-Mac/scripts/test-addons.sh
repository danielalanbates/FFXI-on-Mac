#!/bin/zsh
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
VANAGUIDE_REPO="${HXI_VANAGUIDE_REPO:-$REPO/../vanaguide}"
VANAVOICE_REPO="${HXI_VANAVOICE_REPO:-$REPO/../vanavoice}"

command -v luajit >/dev/null || { print -u2 -r -- 'luajit is required for addon tests'; exit 2; }
command -v swift >/dev/null || { print -u2 -r -- 'swift is required for VanaVoice installer-policy tests'; exit 2; }
[[ -f "$VANAGUIDE_REPO/tools/test_offline.lua" ]] || {
  print -u2 -r -- "VanaGuide tests not found at $VANAGUIDE_REPO"; exit 2
}
[[ -f "$VANAGUIDE_REPO/tools/test_local_guard.sh" ]] || {
  print -u2 -r -- "VanaGuide guard tests not found at $VANAGUIDE_REPO"; exit 2
}
[[ -f "$VANAGUIDE_REPO/tools/test_results_path.sh" ]] || {
  print -u2 -r -- "VanaGuide results-path tests not found at $VANAGUIDE_REPO"; exit 2
}
[[ -f "$VANAVOICE_REPO/addon/tests/test_addon.lua" ]] || {
  print -u2 -r -- "VanaVoice tests not found at $VANAVOICE_REPO"; exit 2
}

print -r -- '==> VanaGuide offline behavior'
(cd "$VANAGUIDE_REPO" && luajit tools/test_offline.lua)
print -r -- '==> VanaGuide local-only harness guard fixtures'
(cd "$VANAGUIDE_REPO" && zsh tools/test_local_guard.sh)
print -r -- '==> VanaGuide results-path guard fixtures'
(cd "$VANAGUIDE_REPO" && zsh tools/test_results_path.sh)
print -r -- '==> Wine cursor visibility extraction'
luajit "$REPO/tools/test_winecursor.lua"
grep -Fqx '/addon load winecursor' "$REPO/addons/default.txt" || {
  print -u2 -r -- 'winecursor is missing from the default addon list'; exit 1
}
if rg -q 'ShowCursor|LoadCursorA|SetCursor' "$REPO/addons/mousediag/mousediag.lua"; then
  print -u2 -r -- 'cursor visibility code still remains in mousediag'; exit 1
fi
print -r -- '==> Bundle source validation guards'
zsh "$REPO/scripts/test-bundle-guards.sh"
print -r -- '==> VanaVoice offline addon behavior'
(cd "$VANAVOICE_REPO" && luajit addon/tests/test_addon.lua)
print -r -- '==> VanaVoice installer world-policy fixtures'
VV_SCRATCH="${VV_SCRATCH:-$HOME/Downloads/hxi-addon-tests-vanavoice-build}" \
  swift build -c release --scratch-path "${VV_SCRATCH:-$HOME/Downloads/hxi-addon-tests-vanavoice-build}" \
    --package-path "$VANAVOICE_REPO/mac" >/dev/null
VV_BIN="$(swift build -c release --scratch-path "${VV_SCRATCH:-$HOME/Downloads/hxi-addon-tests-vanavoice-build}" \
  --package-path "$VANAVOICE_REPO/mac" --show-bin-path)/VanaVoice"
"$VV_BIN" --selftest-install
"$VV_BIN" --selftest-tail
if [[ "${VV_E2E_RENDER:-0}" == 1 ]]; then
  print -r -- '==> VanaVoice addon-to-WAV offline integration'
  VV_E2E_ROOT="$HOME/Downloads/hxi-test-artifacts/vanavoice-addon-e2e"
  VV_DIALOGUE="$VV_E2E_ROOT/addon-dialogue.jsonl"
  VV_RENDER="$VV_E2E_ROOT/render"
  VV_HELPER_OUT="$VV_E2E_ROOT/helper-candidate"
  VV_TEST_DATA="$VV_E2E_ROOT/data"
  VV_ENGINE_HOME="${VV_ENGINE_HOME:-$HOME/Library/Application Support/VanaVoice/engine}"
  mkdir -p "$VV_E2E_ROOT"
  (cd "$VANAVOICE_REPO" && VV_TEST_SINK="$VV_DIALOGUE" luajit addon/tests/test_addon.lua)
  VV_INSTALL=0 VV_SCRATCH="$VV_E2E_ROOT/helper-build" \
    "$VANAVOICE_REPO/mac/bundle.sh" "$VV_HELPER_OUT"
  VV_HELPER_BIN="$VV_HELPER_OUT/VanaVoice.app/Contents/MacOS/VanaVoice"
  [[ -x "$VV_ENGINE_HOME/bin/python3" && -f "$VV_ENGINE_HOME/voices/en_US-ryan-high.onnx" ]] || {
    print -u2 -r -- "local Piper engine/model missing at $VV_ENGINE_HOME; the e2e gate will not download them"
    exit 2
  }
  VV_TEST_DATA_DIR="$VV_TEST_DATA" VV_TEST_ENGINE_HOME="$VV_ENGINE_HOME" \
    "$VV_HELPER_BIN" --captured-line-wav "$VV_RENDER" "$VV_DIALOGUE" \
    2>&1 | tee "$VV_E2E_ROOT/render.log"
  VV_WAV="$VV_RENDER/captured-dialogue.wav"
  [[ -s "$VV_WAV" ]] || { print -u2 -r -- 'offline dialogue WAV is missing or empty'; exit 1; }
  file -b "$VV_WAV" | rg -q '^RIFF.*WAVE audio' || {
    print -u2 -r -- 'offline dialogue output is not a RIFF/WAVE audio file'; exit 1
  }
  rg -q 'addon tail parsed Cid: Take a look at this\.' "$VV_E2E_ROOT/render.log" || {
    print -u2 -r -- 'offline dialogue did not preserve the addon fixture line'; exit 1
  }
  print -r -- "WAV verified: $VV_WAV (not played)"
fi
print -r -- '==> Launcher VanaVoice/Vanaguide policy fixtures'
HXI_PACKAGE="$(mktemp -d "$HOME/Downloads/hxi-addon-tests-launcher.XXXXXXXX")"
trap 'rm -rf -- "$HXI_PACKAGE"' EXIT
mkdir -p "$HXI_PACKAGE/Sources/HorizonXILauncher"
cp "$REPO/app/Package.swift" "$HXI_PACKAGE/Package.swift"
cp -R "$REPO/app/Sources/HorizonXILauncher" "$HXI_PACKAGE/Sources/"
cp "$REPO/app/Sources/HorizonXILauncher/Servers.swift" "$HXI_PACKAGE/Sources/HorizonXILauncher/"
swift build -c release --scratch-path "${HXI_SCRATCH:-$HOME/Downloads/hxi-addon-tests-launcher-build}" \
  --package-path "$HXI_PACKAGE" >/dev/null
HXI_BIN="$(swift build -c release --scratch-path "${HXI_SCRATCH:-$HOME/Downloads/hxi-addon-tests-launcher-build}" \
  --package-path "$HXI_PACKAGE" --show-bin-path)/HorizonXILauncher"
"$HXI_BIN" --selftest-addon-policy
"$HXI_BIN" --selftest-addon-source
"$HXI_BIN" --selftest-addon-installer
"$HXI_BIN" --selftest-addon-profile
"$HXI_BIN" --selftest-addon-scrub
"$HXI_BIN" --selftest-addon-install
"$HXI_BIN" --selftest-cursor-fix
"$HXI_BIN" --selftest-guide-disabled
"$HXI_BIN" --selftest-narration-disabled
print -r -- '==> All offline addon checks passed; no game or server was started.'
