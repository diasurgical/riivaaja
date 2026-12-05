#!/usr/bin/env bash
# pack.sh: check bundle/ against bundle.sha256 and write the encrypted bundle, riivaaja-bundle.tar.xz.gpg,
# next to this script.
#
# bundle/ must hold exactly the files listed in bundle.sha256 (no more, no fewer), each with the listed
# hash. The tar is reproducible (sorted, fixed times, owners and modes), so packing the same files gives
# the same tar.xz on any machine; only the encryption differs between runs. The passphrase comes from
# RIIVAAJA_PASS_KEY, or is asked for.
#
# Needs GNU tar, xz, gpg and sha256sum.
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
list=$here/bundle.sha256
[[ $# -eq 0 ]] || { sed -n '2,10s/^# \{0,1\}//p' "$0"; exit 2; }
[[ -d $here/bundle ]] || { echo "no bundle/ (unpack the current bundle into it first)"; exit 1; }
src=$here/bundle
out=$here
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

cut -c67- "$list" >"$tmp/want"
(cd "$src" && find . ! -type d | sed 's#^\./##' | LC_ALL=C sort) >"$tmp/have"
bad=0
if LC_ALL=C comm -23 "$tmp/want" "$tmp/have" | grep . >"$tmp/missing"; then
	echo "missing from $src:"; sed 's/^/  /' "$tmp/missing"; bad=1
fi
if LC_ALL=C comm -13 "$tmp/want" "$tmp/have" | grep . >"$tmp/extra"; then
	echo "not in bundle.sha256 (add the line if the file belongs in the bundle):"
	(cd "$src" && while IFS= read -r f; do sha256sum "$f"; done <"$tmp/extra") | sed 's/^/  /'; bad=1
fi
if (cd "$src" && find . ! -type d ! -type f | grep -q .); then
	echo "only regular files can go in the bundle:"; (cd "$src" && find . ! -type d ! -type f) | sed 's/^/  /'; bad=1
fi
[[ $bad -eq 0 ]] || exit 1
if ! (cd "$src" && sha256sum --quiet -c "$list"); then
	echo "hash mismatch (wrong version of a file?)"; exit 1
fi

name=riivaaja-bundle
cp "$list" "$tmp/bundle.sha256"
tar --format=posix --pax-option=exthdr.name=%d/PaxHeaders/%f,delete=atime,delete=ctime \
	--mtime=@0 --owner=0 --group=0 --numeric-owner --mode=0644 --no-recursion \
	-cf - -C "$tmp" bundle.sha256 -C "$src" -T "$tmp/want" | xz -9e -T1 >"$tmp/$name.tar.xz"

key=${RIIVAAJA_PASS_KEY:-}
if [[ -z $key ]]; then
	read -rsp "passphrase: " key; echo
	read -rsp "again: " key2; echo
	[[ $key == "$key2" ]] || { echo "passphrases differ"; exit 1; }
fi
printf '%s' "$key" | gpg --batch --yes --quiet --pinentry-mode loopback --passphrase-fd 0 \
	--symmetric --cipher-algo AES256 -o "$out/$name.tar.xz.gpg" "$tmp/$name.tar.xz"

echo "$(sha256sum <"$tmp/$name.tar.xz" | cut -c1-64)  $name.tar.xz (reproducible)"
(cd "$out" && sha256sum "$name.tar.xz.gpg")
