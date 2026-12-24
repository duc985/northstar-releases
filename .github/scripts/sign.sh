#!/usr/bin/env bash
# sign.sh <unsigned apk> <signed apk>: signs with the release key and checks the result.
# Key from KEYSTORE_BASE64 (the keystore file) and KEYSTORE_PROPERTIES (content of keystore.properties);
# VERSION and CODE are what the APK has to contain.
set -euo pipefail
in=$1 out=$2
fail() { echo "::error::$1" >&2; exit 1; }

# Certificate of the release key (public). Any other key would lock every tester out of updates
want_cert=${WANT_CERT:-990c3c98d1704a95143ca11482ba63d4a659aefae35cd4c83d31f27b7e893393}
want_id=io.github.duc985.northstar

[ -n "${KEYSTORE_BASE64:-}" ] && [ -n "${KEYSTORE_PROPERTIES:-}" ] ||
  fail "The key is missing: set KEYSTORE_BASE64 and KEYSTORE_PROPERTIES in the environment \"release\", see RELEASING.md"

tools=$(ls -d "$ANDROID_HOME"/build-tools/*/ | sort -V | tail -1)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# Reads one value like java.util.Properties: spaces around the name, "\" escapes the next character
prop() {
  python3 -I - "$1" <<'PY'
import os, re, sys
text = os.environ["KEYSTORE_PROPERTIES"].lstrip("\ufeff")
for line in text.splitlines():
    m = re.match(r"\s*([\w.]+)\s*[=:]\s*(.*)$", line)
    if m and m.group(1) == sys.argv[1]:
        sys.stdout.write(re.sub(r"\\(.)", r"\1", m.group(2)))
PY
}
KS_PASS=$(prop storePassword) KEY_PASS=$(prop keyPassword) alias=$(prop keyAlias)
[ -n "$KS_PASS" ] && [ -n "$KEY_PASS" ] && [ -n "$alias" ] ||
  fail "KEYSTORE_PROPERTIES needs storePassword, keyAlias and keyPassword"
# GitHub hides only whole secrets in logs, so name the parts too
if [ -n "${GITHUB_ACTIONS:-}" ]; then printf '::add-mask::%s\n' "$KS_PASS" "$KEY_PASS"; fi
export KS_PASS KEY_PASS
printf '%s' "$KEYSTORE_BASE64" | base64 -di > "$tmp/keystore"

# Only signature scheme v2, like the Android Gradle plugin with minSdk 29 (checked: F-Droid can transfer this signature to its own build)
"$tools/apksigner" sign --ks "$tmp/keystore" --ks-key-alias "$alias" --ks-pass env:KS_PASS --key-pass env:KEY_PASS \
  --v1-signing-enabled false --v2-signing-enabled true --v3-signing-enabled false --v4-signing-enabled false \
  --alignment-preserved true --in "$in" --out "$tmp/signed.apk"

certs=$("$tools/apksigner" verify --print-certs "$tmp/signed.apk" | sed -nE 's/.*certificate SHA-256 digest: ([0-9a-f]{64})$/\1/p' | sort -u)
[ "$certs" = "$want_cert" ] || fail "Wrong key: certificate $certs instead of $want_cert"

badging=$("$tools/aapt2" dump badging "$tmp/signed.apk")
grep -q "^package: name='$want_id' versionCode='$CODE' versionName='$VERSION' " <<< "$badging" || fail "Wrong app id or version: $(head -1 <<< "$badging")"
if grep -q '^application-debuggable' <<< "$badging"; then fail "This is a debug build"; fi

mv "$tmp/signed.apk" "$out"
sha256sum "$out"
