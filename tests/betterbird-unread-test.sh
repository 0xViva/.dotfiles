#!/usr/bin/env bash
# Fixture tests for bin/betterbird-unread.
set -euo pipefail

repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
helper="$repo/bin/betterbird-unread"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

pass=0
fail=0

expected_count() {
    local count=$1
    printf '{"visible":true,"glyph":"mail","text":"%s","fontWeight":"bold","glyphColor":"primary","tips":[["Unread","%s"],["Click","Open Betterbird"]]}\n' \
        "$count" "$count"
}

expected_zero() {
    printf '{"visible":true,"glyph":"mail","text":"","tips":[["Unread","0"],["Click","Open Betterbird"]]}\n'
}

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

run_and_check() {
    local name=$1 expected=$2
    shift 2

    local actual rc
    if actual=$("$@"); then
        rc=0
    else
        rc=$?
    fi

    if ((rc != 0)); then
        printf 'not ok - %s (helper exited %d)\n' "$name" "$rc" >&2
        fail=$((fail + 1))
        return
    fi
    check "$name" "$expected" "$actual"
}

# Real Betterbird/Thunderbird files declare A2=numMsgs and A3=numNewMsgs.
# Column ids are assigned per file, so the helper must follow the declaration
# rather than a fixed id. 0x7b = 123 total messages; only numNewMsgs counts.
msf() {
    local file=$1
    shift
    mkdir -p "$(dirname -- "$file")"
    printf '// <!-- <mdb:mork:z v="1.4"/> -->\n< <(a=c)>\n<(A2=numMsgs)(A3=numNewMsgs)>\n{1:^A0 [1(^A2=7b)(^A7=b384)(^A3=0)]}\n' >"$file"
    for value in "$@"; do
        printf '<(^A3=%s)>\n' "$value" >>"$file"
    done
}

# Default roots: sum both inbox files, take the last numNewMsgs in a file (hex),
# and ignore non-inbox files. 0x10 = 16, 0x3 = 3, 0xa = 10.
home="$tmp/home-default"
msf "$home/.thunderbird/Profiles/abc.default/ImapMail/imap.example.com/INBOX.msf" 2 10
msf "$home/.thunderbird/Profiles/abc.default/Mail/pop.example.com/Inbox-1.msf" 3
msf "$home/.thunderbird/Profiles/abc.default/Mail/pop2.example.com/Inbox-2.msf" a
msf "$home/.thunderbird/Profiles/abc.default/ImapMail/imap.example.com/Sent.msf" 99
run_and_check "default roots sum hex inbox counts" "$(expected_count 29)" \
    env -u BETTERBIRD_PROFILE_DIR HOME="$home" "$helper"

# Zero unread still renders the glyph.
home="$tmp/home-zero"
msf "$home/.thunderbird/Profiles/abc.default/ImapMail/imap.example.com/INBOX.msf" 0
run_and_check "zero unread hides the count" "$(expected_zero)" \
    env -u BETTERBIRD_PROFILE_DIR HOME="$home" "$helper"

# No profile directory at all.
home="$tmp/home-empty"
mkdir -p "$home"
run_and_check "missing profile is zero" "$(expected_zero)" \
    env -u BETTERBIRD_PROFILE_DIR HOME="$home" "$helper"

# Environment override wins over the default roots. 0x1a = 26.
home="$tmp/home-override"
msf "$home/.thunderbird/Profiles/abc.default/ImapMail/imap.example.com/INBOX.msf" 10
profile="$tmp/profile-override"
msf "$profile/ImapMail/imap.example.com/INBOX.msf" 1a
run_and_check "BETTERBIRD_PROFILE_DIR overrides HOME" "$(expected_count 26)" \
    env -u BETTERBIRD_PROFILE_DIR HOME="$home" BETTERBIRD_PROFILE_DIR="$profile" "$helper"

# Symlinked profile roots are followed without double counting.
home="$tmp/home-symlink"
msf "$home/.thunderbird/Profiles/abc.default/ImapMail/imap.example.com/INBOX.msf" 3
ln -s .thunderbird "$home/.betterbird"
run_and_check "symlinked roots are deduplicated" "$(expected_count 3)" \
    env -u BETTERBIRD_PROFILE_DIR HOME="$home" "$helper"

# The Betterbird Flatpak stores its profile inside the sandbox's home.
home="$tmp/home-flatpak"
msf "$home/.var/app/eu.betterbird.Betterbird/.thunderbird/Profiles/abc.default/ImapMail/imap.example.com/INBOX.msf" 1a
run_and_check "Flatpak profile is counted" "$(expected_count 26)" \
    env -u BETTERBIRD_PROFILE_DIR HOME="$home" "$helper"

# Column ids can differ between files: A1=numMsgs / A2=numNewMsgs must still
# be read through the numNewMsgs declaration. 0x20 = 32 total, 4 unread.
home="$tmp/home-alt-mapping"
file="$home/.thunderbird/Profiles/abc.default/ImapMail/imap.example.com/INBOX.msf"
mkdir -p "$(dirname -- "$file")"
printf '// <!-- <mdb:mork:z v="1.4"/> -->\n< <(a=c)>\n<(A1=numMsgs)(A2=numNewMsgs)>\n{1:^A0 [1(^A1=20)(^A2=4)]}\n' >"$file"
run_and_check "numNewMsgs column follows the declaration" "$(expected_count 4)" \
    env -u BETTERBIRD_PROFILE_DIR HOME="$home" "$helper"

# A file without a numNewMsgs field is ignored; other inboxes still count.
home="$tmp/home-malformed"
msf "$home/.thunderbird/Profiles/abc.default/ImapMail/imap.example.com/INBOX.msf" 2
mkdir -p "$home/.thunderbird/Profiles/abc.default/ImapMail/broken.example.com"
printf 'not a mork file\n' >"$home/.thunderbird/Profiles/abc.default/ImapMail/broken.example.com/INBOX.msf"
run_and_check "malformed inbox is ignored" "$(expected_count 2)" \
    env -u BETTERBIRD_PROFILE_DIR HOME="$home" "$helper"

printf '%d passed, %d failed\n' "$pass" "$fail"
[[ $fail -eq 0 ]]
