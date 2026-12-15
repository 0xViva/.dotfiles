#!/usr/bin/env bash
# Fixture tests for bin/betterbird-prefs.
set -euo pipefail

repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
helper="$repo/bin/betterbird-prefs"
tmp=$(mktemp -d)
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

check_contains() {
    local name=$1 needle=$2 file=$3
    if grep -Fq -- "$needle" "$file"; then
        printf 'ok - %s\n' "$name"
        pass=$((pass + 1))
    else
        printf 'not ok - %s\n  missing: %s\n' "$name" "$needle" >&2
        fail=$((fail + 1))
    fi
}

check_not_contains() {
    local name=$1 needle=$2 file=$3
    if ! grep -Fq -- "$needle" "$file"; then
        printf 'ok - %s\n' "$name"
        pass=$((pass + 1))
    else
        printf 'not ok - %s\n  unexpected: %s\n' "$name" "$needle" >&2
        fail=$((fail + 1))
    fi
}

write_profiles_ini() {
    local root=$1
    mkdir -p "$root"
    cat >"$root/profiles.ini" <<'EOF'
[Profile0]
Name=default
IsRelative=1
Path=abc.default
Default=1

[Profile1]
Name=other
IsRelative=1
Path=other.default

[Install1234567890]
Default=abc.default
Locked=1
EOF
}

# Default profile is selected from profiles.ini; labels resolve by email even
# when server/identity/smtp ids differ from the machine the config came from.
home="$tmp/home-default"
root="$home/.thunderbird"
write_profiles_ini "$root"
profile="$root/abc.default"
mkdir -p "$profile" "$root/other.default"
cat >"$profile/prefs.js" <<'EOF'
// Mozilla User Preferences
user_pref("mail.identity.id41.useremail", "august@teknologipunktet.no");
user_pref("mail.identity.id41.fullName", "Old August");
user_pref("mail.identity.id42.useremail", "info@teknologipunktet.no");
user_pref("mail.identity.id43.useremail", "other@example.com");
user_pref("mail.server.server9.userName", "faktura@teknologipunktet.no");
user_pref("mail.server.server9.name", "old-faktura");
user_pref("mail.server.server10.userName", "unlisted@example.com");
user_pref("mail.smtpserver.smtp3.username", "kontakt@teknologipunktet.no");
user_pref("mail.smtpserver.smtp3.description", "old-smtp");
user_pref("mail.smtpserver.smtp4.username", "unlisted@example.com");
user_pref("mail.smtpserver.smtp4.description", "Keep Me");
EOF

if env -u BETTERBIRD_PROFILE_DIR HOME="$home" "$helper" >/dev/null; then
    check "default profile succeeds" "0" "0"
else
    check "default profile succeeds" "0" "1"
fi

user_js="$profile/user.js"
check_contains "uses managed header" \
    '// Managed by dotfiles bin/betterbird-prefs; do not edit.' "$user_js"
check_contains "includes portable prefs" \
    'user_pref("browser.theme.content-theme", 0);' "$user_js"
check_contains "includes tag prefs" \
    'user_pref("mailnews.tags.$label1.tag", "Important");' "$user_js"
check_contains "maps identity name by email" \
    'user_pref("mail.identity.id41.fullName", "August hos Teknologipunktet");' "$user_js"
check_contains "maps info identity name" \
    'user_pref("mail.identity.id42.fullName", "Info fra Teknologipunktet");' "$user_js"
check_contains "places mapped signatures above the quote" \
    'user_pref("mail.identity.id41.sig_bottom", false);' "$user_js"
check_not_contains "skips unknown identity signature placement" \
    'mail.identity.id43.sig_bottom' "$user_js"
check_contains "maps server name by username" \
    'user_pref("mail.server.server9.name", "Teknologipunktet Faktura");' "$user_js"
check_contains "maps smtp description by username" \
    'user_pref("mail.smtpserver.smtp3.description", "Nightmail - Teknologipunktet");' "$user_js"
check_not_contains "skips unknown identity" \
    'mail.identity.id43.fullName' "$user_js"
check_not_contains "skips unknown server" \
    'mail.server.server10.name' "$user_js"
check_not_contains "skips unknown smtp server" \
    'mail.smtpserver.smtp4.description' "$user_js"
check "ignores non-default profile" "no" \
    "$( [[ -e $root/other.default/user.js ]] && echo yes || echo no )"

first_hash=$(sha256sum "$user_js" | cut -d' ' -f1)
env -u BETTERBIRD_PROFILE_DIR HOME="$home" "$helper" >/dev/null
second_hash=$(sha256sum "$user_js" | cut -d' ' -f1)
check "rewrites idempotently" "$first_hash" "$second_hash"

# A user-managed user.js is never silently overwritten.
printf 'user_pref("custom.pref", true);\n' >"$user_js"
set +e
env -u BETTERBIRD_PROFILE_DIR HOME="$home" "$helper" >/dev/null 2>"$tmp/err"
rc=$?
set -e
check "refuses unmanaged user.js" "1" "$rc"
check_contains "explains refusal" "refusing to overwrite unmanaged" "$tmp/err"
check "unmanaged file untouched" 'user_pref("custom.pref", true);' "$(cat "$user_js")"

# No profile yet is not an error (fresh machines run setup before first launch).
home="$tmp/home-missing"
mkdir -p "$home"
set +e
env -u BETTERBIRD_PROFILE_DIR HOME="$home" "$helper" >/dev/null 2>"$tmp/missing-err"
rc=$?
set -e
check "missing profile succeeds" "0" "$rc"
check_contains "explains missing profile" "no Betterbird profile found; skipping" "$tmp/missing-err"

# The Flatpak profile location is discovered too.
home="$tmp/home-flatpak"
root="$home/.var/app/eu.betterbird.Betterbird/.thunderbird"
write_profiles_ini "$root"
profile="$root/abc.default"
mkdir -p "$profile"
printf 'user_pref("mail.identity.id7.useremail", "kontakt@teknologipunktet.no");\n' >"$profile/prefs.js"
env -u BETTERBIRD_PROFILE_DIR HOME="$home" "$helper" >/dev/null
check_contains "finds Flatpak profile" \
    'user_pref("mail.identity.id7.fullName", "Teknologipunktet");' "$profile/user.js"

# A symlinked helper still resolves the dotfiles repo containing the config.
home="$tmp/home-symlink"
mkdir -p "$home/bin"
ln -s "$helper" "$home/bin/betterbird-prefs"
root="$home/.thunderbird"
write_profiles_ini "$root"
profile="$root/abc.default"
mkdir -p "$profile"
printf 'user_pref("mail.identity.id7.useremail", "faktura@teknologipunktet.no");\n' >"$profile/prefs.js"
env -u BETTERBIRD_PROFILE_DIR HOME="$home" "$home/bin/betterbird-prefs" >/dev/null
check_contains "symlinked helper resolves repo" \
    'user_pref("mail.identity.id7.fullName", "Teknologipunktet Faktura");' "$profile/user.js"

# An explicit profile dir works without profiles.ini.
home="$tmp/home-explicit"
profile="$tmp/explicit-profile"
mkdir -p "$profile"
printf 'user_pref("mail.identity.id7.useremail", "august.gran@gmail.com");\n' >"$profile/prefs.js"
env HOME="$home" BETTERBIRD_PROFILE_DIR="$profile" "$helper" >/dev/null
check_contains "honours BETTERBIRD_PROFILE_DIR" \
    'user_pref("mail.identity.id7.fullName", "August Justinus Gran");' "$profile/user.js"

printf '%d passed, %d failed\n' "$pass" "$fail"
[[ $fail -eq 0 ]]
