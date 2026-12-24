#!/usr/bin/env bash
# version.sh <source folder>: checks that this source may become a release, prints version, code and commit
set -euo pipefail
src=$1
fail() { echo "::error::$1" >&2; exit 1; }

commit=$(git -C "$src" rev-parse HEAD)
git -C "$src" merge-base --is-ancestor "$commit" origin/main || fail "$commit is not on the main branch of the source code"

gradle=$src/app/build.gradle.kts
version=$(sed -nE 's/^ *versionName = "([0-9]+(\.[0-9]+)+)"$/\1/p' "$gradle")
code=$(sed -nE 's/^ *versionCode = ([0-9]+)$/\1/p' "$gradle")
[[ $version =~ ^[0-9.]+$ && $code =~ ^[0-9]+$ ]] || fail "No version found in app/build.gradle.kts"

if gh api "repos/$GITHUB_REPOSITORY/git/ref/tags/v$version" > /dev/null 2>&1; then
  fail "$version is already published: raise versionName and versionCode first"
fi

changelog=$src/fastlane/metadata/android/en-US/changelogs/$code.txt
[ -s "$changelog" ] || fail "Changelog changelogs/$code.txt is missing"
[ "$(wc -m < "$changelog")" -le 500 ] || fail "Changelog changelogs/$code.txt is longer than 500 characters"

echo "version=$version"
echo "code=$code"
echo "commit=$commit"
