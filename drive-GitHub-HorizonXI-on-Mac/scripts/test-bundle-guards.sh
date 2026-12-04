#!/bin/zsh
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
VANAGUIDE_REPO="${HXI_VANAGUIDE_REPO:-$REPO/../vanaguide}"
SCRATCH="$(mktemp -d "$HOME/Downloads/hxi-bundle-guard-tests.XXXXXXXX")"
trap 'rm -rf -- "$SCRATCH"' EXIT

partial_guide="$SCRATCH/partial-guide"
partial_voice="$SCRATCH/partial-voice"
partial_cursor="$SCRATCH/partial-cursor"
mkdir -p "$partial_guide" "$partial_voice" "$partial_cursor"
: > "$partial_guide/Vanaguide.lua"

if HXI_BINARY=/usr/bin/true HXI_VANAGUIDE_SOURCE="$partial_guide" \
  HXI_VANAVOICE_SOURCE="$REPO/../vanavoice/addon/vanavoice" \
  "$REPO/app/bundle.sh" "$SCRATCH/guide-output" >"$SCRATCH/guide.log" 2>&1; then
  print -u2 -r -- 'FAIL: partial Vanaguide source unexpectedly passed bundle validation'
  exit 1
fi
if ! grep -Fq 'incomplete Vanaguide source; missing core/guide.lua' "$SCRATCH/guide.log"; then
  cat "$SCRATCH/guide.log" >&2
  print -u2 -r -- 'FAIL: partial Vanaguide source failed for an unexpected reason'
  exit 1
fi
if [[ -e "$SCRATCH/guide-output/FFXI-on-Mac.app" ]]; then
  print -u2 -r -- 'FAIL: invalid guide source left a staged app behind'
  exit 1
fi
print -r -- 'ok   incomplete Vanaguide source rejected before staging'

if HXI_BINARY=/usr/bin/true HXI_VANAGUIDE_SOURCE="$VANAGUIDE_REPO/Vanaguide" \
  HXI_VANAVOICE_SOURCE="$partial_voice" \
  "$REPO/app/bundle.sh" "$SCRATCH/voice-output" >"$SCRATCH/voice.log" 2>&1; then
  print -u2 -r -- 'FAIL: partial VanaVoice source unexpectedly passed bundle validation'
  exit 1
fi
if ! grep -Fq 'incomplete VanaVoice source; missing vanavoice.lua' "$SCRATCH/voice.log"; then
  cat "$SCRATCH/voice.log" >&2
  print -u2 -r -- 'FAIL: partial VanaVoice source failed for an unexpected reason'
  exit 1
fi
if [[ -e "$SCRATCH/voice-output/FFXI-on-Mac.app" ]]; then
  print -u2 -r -- 'FAIL: invalid voice source left a staged app behind'
  exit 1
fi
print -r -- 'ok   incomplete VanaVoice source rejected before staging'

if HXI_BINARY=/usr/bin/true HXI_VANAGUIDE_SOURCE="$VANAGUIDE_REPO/Vanaguide" \
  HXI_VANAVOICE_SOURCE="$REPO/../vanavoice/addon/vanavoice" \
  HXI_WINECURSOR_SOURCE="$partial_cursor" \
  "$REPO/app/bundle.sh" "$SCRATCH/cursor-output" >"$SCRATCH/cursor.log" 2>&1; then
  print -u2 -r -- 'FAIL: partial winecursor source unexpectedly passed bundle validation'
  exit 1
fi
if ! grep -Fq 'incomplete winecursor source; missing winecursor.lua' "$SCRATCH/cursor.log"; then
  cat "$SCRATCH/cursor.log" >&2
  print -u2 -r -- 'FAIL: partial winecursor source failed for an unexpected reason'
  exit 1
fi
if [[ -e "$SCRATCH/cursor-output/FFXI-on-Mac.app" ]]; then
  print -u2 -r -- 'FAIL: invalid winecursor source left a staged app behind'
  exit 1
fi
print -r -- 'ok   incomplete winecursor source rejected before staging'
