#!/usr/bin/env bash
# unpack.sh BUNDLE.tar.xz.gpg DESTDIR: decrypt and extract a bundle. The passphrase comes from
# RIIVAAJA_PASS_KEY, or is asked for.
#
# DESTDIR then holds toolchain/ (mount it as /opt/toolchain in the image) and golden/.
set -euo pipefail
[[ $# -eq 2 ]] || { sed -n '2,5s/^# \{0,1\}//p' "$0"; exit 2; }
bundle=$1
mkdir -p "$2"
dest=$(cd "$2" && pwd)

key=${RIIVAAJA_PASS_KEY:-}
[[ -n $key ]] || { read -rsp "passphrase: " key; echo; }
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
if ! printf '%s' "$key" | gpg --batch --quiet --yes --pinentry-mode loopback --passphrase-fd 0 \
	--decrypt -o "$tmp" "$bundle" 2>/dev/null; then
	echo "can't decrypt $bundle (wrong passphrase, or a damaged bundle)"; exit 1
fi
xz -dc "$tmp" | tar -xf - -C "$dest"

