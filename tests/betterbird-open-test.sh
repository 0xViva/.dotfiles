#!/usr/bin/env bash
# Fixture tests for bin/betterbird-open.
set -euo pipefail

repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
helper="$repo/bin/betterbird-open"
bash_bin=$(command -v bash)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

fakebin="$tmp/bin"
marker="$tmp/marker"
mkdir -p "$fakebin"

pass=0
fail=0

check() {
    local name=$1 expected=$2 actual=$3
    if [[ $actual == "$expected" ]]; then
        printf 'ok - %s\n' "$name"
        pass=$((pass + 1))
    else
        printf 'not ok - %s\n  expected: %s\n  actual:   %s\n' \
            "$name" "$expected" "$actual" >&2
        fail=$((fail + 1))
    fi
}

cat >"$fakebin/betterbird" <<'EOF'
#!/bin/sh
printf 'native %s\n' "$*" >"$MARKER"
EOF
chmod +x "$fakebin/betterbird"

MARKER="$marker" PATH="$fakebin" "$bash_bin" "$helper" --probe
check "prefers the native binary" "native --probe" "$(cat "$marker")"

rm "$fakebin/betterbird"
cat >"$fakebin/flatpak" <<'EOF'
#!/bin/sh
if [ "$1" = "info" ]; then
    exit 0
fi
if [ "$1" = "run" ]; then
    printf 'flatpak %s\n' "$*" >"$MARKER"
    exit 0
fi
exit 1
EOF
chmod +x "$fakebin/flatpak"

MARKER="$marker" PATH="$fakebin" "$bash_bin" "$helper" --probe
check "falls back to the Flatpak" "flatpak run eu.betterbird.Betterbird --probe" "$(cat "$marker")"

rm "$fakebin/flatpak"
set +e
PATH="$fakebin" "$bash_bin" "$helper" >/dev/null 2>"$tmp/err"
rc=$?
set -e
check "reports a missing client" "1" "$rc"
check "missing client message" \
    "betterbird-open: Betterbird is not installed (native or Flatpak)" \
    "$(cat "$tmp/err")"

printf '%d passed, %d failed\n' "$pass" "$fail"
[[ $fail -eq 0 ]]
