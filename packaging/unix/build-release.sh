#!/bin/sh
set -eu

cd "$(dirname "$0")/../.."
case "$(uname -s):$(uname -m)" in
    Linux:x86_64) platform=Linux-x64; cpu=x86-64 ;;
    Linux:aarch64) platform=Linux-arm64; cpu=generic ;;
    Darwin:arm64) platform=macOS-arm64; cpu=generic ;;
    *) printf 'Unsupported release host: %s\n' "$(uname -sm)" >&2; exit 1 ;;
esac

BLOOD_CPU="$cpu" blood build -o build/hound
version=$(./build/hound --version | sed -n 's/^Bloodhound \([0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\)$/\1/p')
manifest=$(sed -n 's/^ *version: "\([^"]*\)".*/\1/p' package.blood)
if [ -z "$version" ] || [ "$version" != "$manifest" ]; then
    printf 'Executable and manifest versions do not match.\n' >&2
    exit 1
fi
if [ "${GITHUB_REF_TYPE:-}" = tag ] && [ "$GITHUB_REF_NAME" != "v$version" ]; then
    printf 'Release tag must match v%s.\n' "$version" >&2
    exit 1
fi

fixture=$(mktemp -d)
trap 'rm -rf -- "$fixture"' 0
printf 'release smoke test\n' > "$fixture/sample.txt"
./build/hound browse --help > "$fixture/help"
grep -q -- '--palette' "$fixture/help"
./build/hound search --exact --files sample.txt "$fixture" > "$fixture/result"
grep -q '/sample.txt$' "$fixture/result"
./build/hound search --advanced 'ext:txt content:"smoke test"' "$fixture" > "$fixture/result"
grep -q '/sample.txt$' "$fixture/result"
./build/hound rename "$fixture/sample.txt" renamed.txt > "$fixture/result"
trashed=$(./build/hound delete --yes "$fixture/renamed.txt")
test ! -e "$fixture/renamed.txt"
./build/hound restore "$trashed" > "$fixture/result"
grep -q 'release smoke test' "$fixture/renamed.txt"

mkdir -p build/release
archive="build/release/Bloodhound-$version-$platform.tar.gz"
tar -czf "$archive" -C build hound -C .. README.md
printf 'Packaged %s\n' "$archive"
