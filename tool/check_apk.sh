#!/usr/bin/env bash
# Fails unless an APK is the expected app and version, signed with the expected key.
# Usage: tool/check_apk.sh <apk> <package> <version code> <version> <certificate SHA-256>
set -euo pipefail

apk=$1 package=$2 code=$3 version=$4 certificate=$5
tools=$(ls -d "$ANDROID_HOME"/build-tools/*/ | sort -V | tail -1)

# Also fails if the APK was changed after signing. The source stamp is Google's
# own mark, not the app's signing key.
signers=$("${tools}apksigner" verify --print-certs "$apk" | grep 'certificate SHA-256 digest' | grep -v '^Source Stamp')
if [ "$(sed 's/.*: //' <<< "$signers" | sort -u)" != "$certificate" ]; then
  echo "Wrong signing key: $signers"
  exit 1
fi

badging=$("${tools}aapt2" dump badging "$apk")
expected="package: name='$package' versionCode='$code' versionName='$version' "
if [[ $badging != "$expected"* ]]; then
  echo "Expected $expected"
  echo "but got  $(head -1 <<< "$badging")"
  exit 1
fi
echo "$apk is $package $version (build $code), signed with the expected key."
