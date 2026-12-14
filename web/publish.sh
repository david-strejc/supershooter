#!/bin/sh
# Publish only a trusted CI export. Never overwrite an existing version.
# Usage: publish.sh PIPELINE_IID LINUX_EXPORT [WINDOWS_EXPORT [MACOS_EXPORT]]
set -eu
dir=${DISPATCH_DATA:-$(dirname "$0")/data}
case "${1:-}" in ''|*[!0-9]*) exit 2;; esac
test "$1" -gt 0
test -s "$2"
mkdir -p "$dir"
file="$dir/$1.x86_64"
test ! -e "$file"
cp "$2" "$file"
# Copy an optional platform export beside the Linux build and print its manifest entry.
extra() {
	test -s "$3" || return 1
	test ! -e "$dir/$1.$2" || return 1
	cp "$3" "$dir/$1.$2"
	printf ',"%s":{"sha256":"%s","bytes":%s}' "$4" "$(sha256sum "$dir/$1.$2" | cut -d' ' -f1)" "$(wc -c <"$dir/$1.$2")"
}
platforms=""
if [ -n "${3:-}" ]; then platforms=$(extra "$1" exe "$3" windows); fi
if [ -n "${4:-}" ]; then platforms="$platforms$(extra "$1" macos.zip "$4" macos)"; fi
sum=$(sha256sum "$file" | cut -d' ' -f1)
signature=$(printf "%s:%s" "$1" "$sum" | openssl dgst -sha256 -sign "${DISPATCH_KEY:-$HOME/.config/dead-letter/release.pem}" | base64 -w0)
printf '{"version":%s,"sha256":"%s","bytes":%s,"signature":"%s"%s}\n' "$1" "$sum" "$(wc -c <"$file")" "$signature" "$platforms" > "$dir/release.tmp"
mv "$dir/release.tmp" "$dir/release.json"
