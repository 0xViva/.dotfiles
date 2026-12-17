# dotfiles

Minimal, opinionated dotfiles managed with [GNU stow](https://www.gnu.org/software/stow/).
One manifest, one command, two setups: Arch and macOS.

## Install

```bash
./setup.sh <arch|macos>
```

Installs system packages from `packages.yaml`, stows configs, installs CLI
tools with `mise`, and sets up fish (the default shell). Safe to re-run. Every
step is idempotent.

On the Apple Silicon machine, `arch` sees the hardware layer at
`/usr/share/omarchy` and uses the archmac manifest instead: the same Hyprland +
Noctalia setup as plain Arch, on the Apple Silicon hardware layer. The manifest
lists the packages the dotfiles need; Zen and Ghostty come from the hardware
layer's repo. SDDM starts `bin/hyprland-session` directly (no uwsm or
vendor session entry) and uses the stock `maya` theme; Plymouth uses `bgrt`.
The hardware layer stays installed for its kernel, firmware and boot packages,
but none of its desktop config starts: `bin/archmac-system-setup` installs the
native session and stock themes, and setup masks the extra desktop user
services. Update the hardware stack with `hardware-update` (keyrings, system
packages, boot verification) instead of the full desktop update, which would
migrate the desktop config and restart its shell. Noctalia handles idle/lock
(`noctalia/config.toml`); a small user service follows AC/battery changes using
`powerprofilesctl` directly.

## Structure

```
setup.sh          # entry point: system packages → stow → mise install
packages.yaml     # system packages + stow targets per OS
mise/config.toml  # user CLI tool versions, installed by setup after stow
stow.fish         # symlink targets: .ssh→~/.ssh, hypr→~/.config/hypr, obsidian→~/obsidian/August, rest→~/.config/<name>
bin/              # helper scripts (stowed to ~/.config/bin, on PATH via fish)
betterbird/       # shared Betterbird prefs + email→label map, applied by bin/betterbird-prefs
fontconfig/       # OpenMono as the user-level default for generic font families
docs/             # human notes (pstack setup)
rclone/           # non-secret rclone settings (secrets live in the gitignored .env)
<config dirs>/    # one stowed folder per app (hypr, noctalia, nvim, rex, …)
```

## Package management

`packages.yaml` owns system packages and AUR packages. That covers the desktop,
fish, stow, git, gpg, systemd integration, and rclone because the user service
calls `/usr/bin/rclone`. The rclone Google Drive mount is enabled on both Arch
targets; the monthly `rclone-backup` and `obsidian-backup` timers are only
enabled on the plain Arch desktop. `mise/config.toml` owns user CLI tools, with
pinned or `latest` versions. `setup.sh` runs `mise install` after stowing on every target.
Arch Linux ARM has no `mise` package, so archmac installs the upstream CLI into
`~/.local/bin`; the hardware layer's tool config is left alone. Fish activates
mise for interactive shells and puts the shims on PATH before the tty1 session
starts, so keybindings and scripts see the same tools as an interactive shell.

## Config inventory

Every tracked dir is either stowed above, or deliberate:
`docs/` = human notes (not stowed), `gpg/` = setup script run by `setup.sh`,
`udev/` = root-installed rule, `obsidian/` = vault settings stowed into
`~/obsidian/August` (LiveSync credentials are gitignored), `rclone/` = settings
env read by the mount service, `rclone-backup`, and `obsidian-backup` (secrets
live in the gitignored `.env`; see `.env.example`). `betterbird/` holds portable shared
preferences and email-to-display-name mappings; `bin/betterbird-prefs` turns
them into `user.js` in the active profile without copying profile-local IDs or
credentials. `hypr/` and `noctalia/` are stowed on
every Arch target; on archmac the hardware layer's own hypr files are adopted
by stow first. Plain Arch also stows `noctalia-desktop/`, which disables idle
suspend on the desktop; archmac keeps its laptop suspend.
Fresh machine: clone the repo and run setup. The package manager installs fish,
stow, git, gpg, and mise; setup installs the rest of the CLI tools.
