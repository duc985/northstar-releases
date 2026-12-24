#!/usr/bin/env bash
# draft.sh <apk> <changelog>: creates the draft release v$VERSION. Never publishes anything
set -euo pipefail
apk=$1 changelog=$2 tag=v$VERSION guide=Northstar-User-Guide.pdf
fail() { echo "::error::$1" >&2; exit 1; }

if gh release view "$tag" -R "$GITHUB_REPOSITORY" > /dev/null 2>&1; then
  fail "There is already a release or draft $tag. Delete the draft to build this version again"
fi

{
  cat "$changelog"
  printf '\n\n---\nSource code: [%s](https://github.com/%s/tree/%s)  \nSHA-256 of the APK: `%s`\n' \
    "${COMMIT:0:7}" "$SOURCE" "$COMMIT" "$(sha256sum "$apk" | cut -d' ' -f1)"
} > notes.md

# The README links to the guide of the latest release, so every release carries one: take over the last one
files=("$apk")
if gh release download -R "$GITHUB_REPOSITORY" -p "$guide"; then
  files+=("$guide")
else
  echo "::warning::The latest release has no $guide, add it to the draft by hand"
fi

url=$(gh release create "$tag" "${files[@]}" -R "$GITHUB_REPOSITORY" --draft --target main --title "Northstar $VERSION" --notes-file notes.md)
echo "$url"
echo "Draft for **$VERSION**: $url. Testers get it only after \"Publish release\"." >> "$GITHUB_STEP_SUMMARY"
