#!/usr/bin/env bash
# Fixture tests for bin/obsidian-backup.
set -euo pipefail

repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
helper="$repo/bin/obsidian-backup"
tmp=$(mktemp -d /tmp/obsidian-backup-test.XXXXXX)
trap 'rm -rf "$tmp"' EXIT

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

# Run a copy of the helper inside a throwaway repo so the test never reads the
# real .env credentials and can use rclone's local backend as the remote.
test_repo="$tmp/repo"
mkdir -p "$test_repo/bin" "$test_repo/rclone"
cp "$helper" "$test_repo/bin/obsidian-backup"
chmod +x "$test_repo/bin/obsidian-backup"
printf 'RCLONE_CONFIG_GDRIVE_TYPE=drive\n' >"$test_repo/rclone/rclone.env"
printf "RCLONE_CONFIG_GDRIVE_TOKEN='dummy'\n" >"$test_repo/.env"

vault="$tmp/vault/August"
config="$tmp/dotfiles/obsidian/.obsidian"
remote="$tmp/GoogleDrive/Obsidian"
mkdir -p "$vault/Notes" "$vault/Empty folder" "$config" "$remote"
printf 'setting = true\n' >"$config/app.json"
printf 'note\n' >"$vault/Notes/note.md"
ln -s "$config" "$vault/.obsidian"

# Controlled timestamps prove each run creates a new dated snapshot.
fakebin="$tmp/bin"
mkdir -p "$fakebin"
stamp="$tmp/stamp"
cat >"$fakebin/date" <<'EOF'
#!/bin/sh
cat "$OBSIDIAN_BACKUP_TEST_STAMP"
EOF
chmod +x "$fakebin/date"

run_backup() {
    printf '%s\n' "$1" >"$stamp"
    PATH="$fakebin:$PATH" \
    OBSIDIAN_BACKUP_TEST_STAMP="$stamp" \
    OBSIDIAN_VAULT="$vault" \
    OBSIDIAN_BACKUP_REMOTE=":local:$remote" \
        "$test_repo/bin/obsidian-backup" >/dev/null
}

run_backup 2026-01-01_00-00-00
first="$remote/2026-01-01_00-00-00"
check "first dated snapshot exists" "yes" "$( [[ -d $first ]] && echo yes || echo no )"
check "note is copied" "note" "$(cat "$first/Notes/note.md")"
check "empty directory is copied" "yes" "$( [[ -d $first/Empty\ folder ]] && echo yes || echo no )"
check "symlinked .obsidian is followed" "yes" \
    "$( [[ -f $first/.obsidian/app.json && ! -L $first/.obsidian ]] && echo yes || echo no )"
check "followed settings content matches" "setting = true" "$(cat "$first/.obsidian/app.json")"

run_backup 2026-02-01_00-00-00
second="$remote/2026-02-01_00-00-00"
check "second dated snapshot exists" "yes" "$( [[ -d $second ]] && echo yes || echo no )"
check "older snapshot is retained" "yes" "$( [[ -f $first/Notes/note.md ]] && echo yes || echo no )"
check "snapshot count grows" "2" "$(find "$remote" -mindepth 1 -maxdepth 1 -type d | wc -l | tr -d ' ')"

# A failed verification must remove the partial snapshot.
failed_stamp=2026-03-01_00-00-00
printf '%s\n' "$failed_stamp" >"$stamp"
cat >"$fakebin/rclone" <<EOF
#!/usr/bin/env bash
for arg in "\$@"; do
    case "\$arg" in
        check) exit 1 ;;
    esac
done
exec /usr/bin/rclone "\$@"
EOF
chmod +x "$fakebin/rclone"
set +e
PATH="$fakebin:$PATH" \
OBSIDIAN_BACKUP_TEST_STAMP="$stamp" \
OBSIDIAN_VAULT="$vault" \
OBSIDIAN_BACKUP_REMOTE=":local:$remote" \
    "$test_repo/bin/obsidian-backup" >/dev/null 2>"$tmp/err"
rc=$?
set -e
check "failed backup exits non-zero" "1" "$rc"
check "failed backup removes partial snapshot" "no" \
    "$( [[ -e $remote/$failed_stamp ]] && echo yes || echo no )"
check "previous snapshots survive failure" "2" \
    "$(find "$remote" -mindepth 1 -maxdepth 1 -type d | wc -l | tr -d ' ')"

printf '%d passed, %d failed\n' "$pass" "$fail"
[[ $fail -eq 0 ]]
