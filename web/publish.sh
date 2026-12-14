#!/bin/sh
# Publish only a trusted CI export. Never overwrite an existing version.
# Usage: publish.sh PIPELINE_IID LINUX_EXPORT [WINDOWS_EXPORT]
set -eu
dir=${DISPATCH_DATA:-$(dirname "$0")/data}
case "${1:-}" in ''|*[!0-9]*) exit 2;; esac
test "$1" -gt 0
test -s "$2"
mkdir -p "$dir"
file="$dir/$1.x86_64"
test ! -e "$file"
cp "$2" "$file"
windows=""
if [ -n "${3:-}" ]; then
	test -s "$3"
	test ! -e "$dir/$1.exe"
	cp "$3" "$dir/$1.exe"
	windows=$(printf ',"windows":{"sha256":"%s","bytes":%s}' "$(sha256sum "$dir/$1.exe" | cut -d' ' -f1)" "$(wc -c <"$dir/$1.exe")")
fi
sum=$(sha256sum "$file" | cut -d' ' -f1)
signature=$(printf "%s:%s" "$1" "$sum" | openssl dgst -sha256 -sign "${DISPATCH_KEY:-$HOME/.config/dead-letter/release.pem}" | base64 -w0)
printf '{"version":%s,"sha256":"%s","bytes":%s,"signature":"%s"%s}\n' "$1" "$sum" "$(wc -c <"$file")" "$signature" "$windows" > "$dir/release.tmp"
mv "$dir/release.tmp" "$dir/release.json"
