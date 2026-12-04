#!/bin/zsh
# drive-mirror.sh — refresh the read-only copy of the FFXI repositories in Google Drive.
#
#   scripts/drive-mirror.sh "<...>/My Drive/Code/FFXI-remote"
#
# One shot, run by hand on the Mac after merging. Writes, per repository: the default branch's
# files (only what changed since the last run) and a git bundle with every branch and tag.
# It only ever deletes files that it can see were removed upstream, inside its own folders.
#
# Copyright (c) 2026 Daniel Bates / Bates LLC. All rights reserved.
set -euo pipefail

dest="${1:?usage: drive-mirror.sh <destination folder>}"
repos=(FFXI-on-Mac vanaguide vanavoice vanagear)
state="$dest/.mirror-state"
# Apple's git: Homebrew's has stalled on HTTPS here. gh supplies the login (vanavoice is private).
git() { /usr/bin/git -c credential.helper= -c 'credential.helper=!gh auth git-credential' "$@"; }

# Refuse a folder that holds something else.
if [[ -d "$dest" && ! -f "$state" && -n "$(ls -A "$dest")" ]]; then
  print -u2 -- "refusing: $dest is not empty and was not made by this script"
  exit 1
fi
mkdir -p "$dest/bundles"
touch "$state"

tmp="$(mktemp -d "${TMPDIR:-/tmp}/ffxi-mirror.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT
: > "$tmp/state"

for repo in $repos; do
  git clone -q --mirror "https://github.com/danielalanbates/$repo.git" "$tmp/$repo.git"
  branch="$(git -C "$tmp/$repo.git" symbolic-ref --short HEAD)"
  new="$(git -C "$tmp/$repo.git" rev-parse "$branch")"
  refs="$(git -C "$tmp/$repo.git" for-each-ref --format='%(objectname)%(refname)' refs/heads refs/tags | shasum | cut -c1-12)"
  read -r old oldrefs <<< "$(awk -v r="$repo" '$1==r{print $2, $4}' "$state")" || true
  files="$dest/$repo"

  if [[ -n "${old:-}" && -d "$files" ]] && git -C "$tmp/$repo.git" cat-file -e "$old^{commit}" 2>/dev/null; then
    # Only the difference, so an unchanged file is not uploaded again.
    git -C "$tmp/$repo.git" diff --no-renames --name-only --diff-filter=D -z "$old" "$new" |
      while IFS= read -r -d '' f; do rm -f -- "$files/$f"; done
    changed=()
    git -C "$tmp/$repo.git" diff --no-renames --name-only --diff-filter=d -z "$old" "$new" |
      while IFS= read -r -d '' f; do changed+=("$f"); done
    (( ${#changed} )) && git -C "$tmp/$repo.git" archive "$new" -- "${changed[@]}" | tar -x -C "$files"
  else
    mkdir -p "$files"
    git -C "$tmp/$repo.git" archive "$new" | tar -x -C "$files"
  fi

  if [[ "${oldrefs:-}" != "$refs" || ! -f "$dest/bundles/$repo.bundle" ]]; then
    git -C "$tmp/$repo.git" bundle create -q "$tmp/$repo.bundle" --branches --tags HEAD
    git -C "$tmp/$repo.git" bundle verify -q "$tmp/$repo.bundle" >/dev/null
    cp "$tmp/$repo.bundle" "$dest/bundles/$repo.bundle"
  fi
  print -r -- "$repo $new $branch $refs" >> "$tmp/state"
  print -- "$repo: $branch ${new:0:8}"
  rm -rf "$tmp/$repo.git" "$tmp/$repo.bundle"
done

cp "$tmp/state" "$state"
{
  print -- "# FFXI project — read-only copy"
  print -- ""
  print -- "Copyright (c) 2026 Daniel Bates / Bates LLC. All rights reserved. https://batesai.org · help@batesai.org"
  print -- ""
  print -- "**GitHub is the source of truth. Do not edit these files:** changes here are overwritten."
  print -- "Start with \`FFXI-on-Mac/AGENTS.md\`."
  print -- ""
  print -- "| Folder | Branch | Commit | Repository |"
  print -- "|---|---|---|---|"
  while read -r repo sha branch refs; do
    print -- "| \`$repo/\` | $branch | ${sha:0:8} | https://github.com/danielalanbates/$repo |"
  done < "$state"
  print -- ""
  print -- "\`bundles/<repo>.bundle\` holds every branch and tag: \`git clone bundles/<repo>.bundle\`."
  print -- "Refreshed $(date '+%Y-%m-%d %H:%M %Z') by \`FFXI-on-Mac/scripts/drive-mirror.sh\`."
} > "$dest/README.md"
print -- "done: $dest"
