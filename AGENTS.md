# AGENTS.md

Instructions for AI coding agents (Claude Code, Google Antigravity, and others)
working in this repository.

## Purpose

Personal dotfiles that set up a development environment with one command on:

- **macOS** (primary machine)
- **Windows**, native and without WSL
- **Arch Linux** (Hyprland Wayland desktop)
- **Ubuntu Linux** (legacy, still supported)

## Current state

This repo is being migrated from Ubuntu-only bash scripts to
[chezmoi](https://www.chezmoi.io).

- Done: dotfiles (`.zshrc`, `.bashrc`, `.zprofile`, `.gitconfig`, `.vimrc`, `.tmux.conf`,
  Ghostty config) are chezmoi templates under `home/`.
- Done: macOS packages (`packages/Brewfile`, installed by
  `home/.chezmoiscripts/darwin/run_onchange_before_10-install-packages.sh.tmpl`
  without upgrading anything already installed).
- Done: Arch Linux + Hyprland setup in `home/.chezmoiscripts/linux/`
  (distro-branched via `.chezmoi.osRelease.id`), official packages in
  `packages/pacman.txt` and `packages/pacman-desktop.txt`, Hyprland 0.57+ Lua
  config (`home/dot_config/hypr/hyprland.lua`), `hypridle.conf`,
  `hyprlock.conf`, `hyprpaper.conf`, Waybar (`home/dot_config/waybar/`),
  Wofi (`home/dot_config/wofi/`), Dunst (`home/dot_config/dunst/`),
  Ghostty, Wayland `fcitx5` + `mozc`, and `wl-copy` in tmux. Machine-specific
  display/touch overrides live outside the repo in `~/.config/hypr/local.lua`.
- Done, **not yet tested on Ubuntu**: Ubuntu setup in
  `home/.chezmoiscripts/linux/` (apt/snap packages from `packages/*.txt`,
  Syncthing and Tailscale repos, GNOME/fcitx5 settings, Nerd Fonts, vim and
  tmux plugins, zsh as login shell). Desktop-only parts are gated on
  `.is_desktop`, which `chezmoi init` asks for on Linux.
- Done: Windows setup with winget packages from
  `packages/winget*.txt` (work-only tools in `winget-work.txt` are gated on
  `.is_work_machine`, personal-only apps like `Google.Antigravity` in
  `winget-personal.txt` on `not .is_work_machine`), a shared PowerShell profile in
  `home/dot_config/powershell/profile.ps1` (loaded from the Documents profiles
  by a script, because OneDrive may redirect Documents), Windows-specific Git
  core settings in `home/dot_gitconfig.tmpl` (`nvim`, `sshCommand`, `symlinks`,
  `fscache`, `fsmonitor`), and a Windows Terminal profile and color scheme added
  as a JSON fragment (it does not overwrite the user's `settings.json`).
- Windows uses Neovim (`Neovim.Neovim`, sharing `home/dot_config/nvim/` via
  `XDG_CONFIG_HOME`); `.vimrc` stays Unix-only.
- Neovim config in `home/dot_config/nvim/`: started from kickstart.nvim, with
  catppuccin, oil.nvim and the user's `.vimrc` options and keys. Plugins are
  managed by `vim.pack` (built into Neovim 0.12); `nvim-pack-lock.json` pins
  their versions and is committed. After updating plugins in nvim, copy the
  lockfile back with `chezmoi re-add`. The old `.vimrc` stays in use for vim.
- Done: AI coding agent tools, skills, and plugins across all OSes — Claude Code
  and Claude Desktop (Brewfile / winget / Ubuntu apt + native installer / Arch
  native installer + `manual/arch.md` for AUR), Antigravity on personal machines
  only (`not .is_work_machine`), shared standalone skills in
  `home/.chezmoiexternal.toml.tmpl` (`~/.claude/skills/`, exposed to Antigravity
  via `home/dot_gemini/config/skills.json`), and user-scope plugins from
  `packages/claude-plugins.txt` installed by
  `run_onchange_after_60-agent-plugins.*` (and imported into `agy` on personal
  machines).
- When you migrate a file, move it with `git mv` in the same change so that
  git history follows it.
- Update this section as the migration progresses.

## Layout (chezmoi)

`.chezmoiroot` contains `home`, so chezmoi reads only `home/`. Repo files such
as this one, `README.md`, `LICENSE` and `packages/` are never copied into `~`.

```
.chezmoiroot                   # "home"
manual/                        # per-OS manual setup guides (e.g. manual/arch.md), not managed by chezmoi
packages/                      # Brewfile (macOS); pacman*.txt (Arch); apt*.txt, snap*.txt (Ubuntu); winget*.txt (Windows)
remote/zshrc                   # minimal zshrc for servers; copied by hand, not managed by chezmoi
home/
  .chezmoi.toml.tmpl           # per-machine prompts: name, email, signing_key, is_work_machine
  .chezmoiignore               # decides which files go to which OS
  .chezmoiexternal.toml.tmpl   # external downloads: vim-plug, tpm, zsh plugins (Linux)
  dot_*                        # files that become ~/.*  (add .tmpl if templated)
  dot_config/                  # becomes ~/.config/
  dot_config/powershell/        # shared PowerShell profile (Windows)
  AppData/                     # Windows-only files, e.g. Windows Terminal fragment
  .chezmoiscripts/{darwin,linux,windows}/   # run_once_ / run_onchange_ scripts;
                                            # .chezmoiignore limits each folder to its OS
```

Template data available in every template: `.name`, `.email`, `.signing_key`
(may be empty, which turns off commit signing), `.is_work_machine` and
`.is_desktop` (always true on macOS and Windows).

chezmoi naming rules: `dot_` becomes `.`, `private_` sets 0600/0700 permissions,
`executable_` sets the executable bit, `.tmpl` means a Go template, and
`run_onchange_` scripts re-run whenever their rendered content changes.

## Rules

### Safety

- **Never run `chezmoi apply`, `chezmoi init --apply`, or any install script
  without the user's explicit approval.** They change the real home directory
  and system packages. To preview, use `chezmoi diff` or
  `chezmoi apply --dry-run --verbose`.
- Do not edit files in `~` directly. Edit the source files in this repo.
- **The live config on the user's machine is the source of truth.** On that
  machine, templates must render byte-for-byte to the existing files, so
  `chezmoi diff` is empty. Never change a setting the user already has. When
  the repo has something the live config lacks (or the other way round), show
  the user the diff and let them decide whether to merge or delete it. Never
  delete repo content on your own.
- Never commit secrets: SSH keys, AWS credentials, VPN configs, tokens, or
  work-internal hostnames. Get secrets at apply time through chezmoi's
  Bitwarden integration (`bitwarden`, `bitwardenFields`), or leave them out of
  the repo.
- Never overwrite or move `~/.ssh`, `~/.aws` or similar folders as part of
  setup.

### Cross-platform

- Shared files must not contain OS-specific paths or commands. Put those behind
  template conditionals:
  `{{ if eq .chezmoi.os "darwin" }}…{{ else if eq .chezmoi.os "linux" }}…{{ end }}`
  (Windows is `"windows"`).
- Never hard-code a username, home path or email. Use `{{ .chezmoi.homeDir }}`,
  `{{ .chezmoi.username }}`, or data from `.chezmoi.toml.tmpl`.
- Keep work-specific settings (VPN aliases, internal repos, work git identity)
  behind `{{ if .is_work_machine }}`.
- Use `.chezmoiignore` to keep files off OSes where they don't apply (zsh and
  tmux on Windows, the PowerShell profile on Unix).
- Prefer tools that run on all three OSes: starship, fzf, ripgrep, bat, ghq,
  git, vim/neovim.

### Packages

- Package lists live in `packages/`, one file per package manager. Add a package
  by editing the list, not by adding commands to a script.
- macOS uses Homebrew (`brew bundle --file=packages/Brewfile`).
  Windows uses winget. Arch Linux uses pacman (`packages/pacman*.txt`).
  Ubuntu uses apt, plus snap only when apt doesn't have the package.
- Avoid `curl | sh` installers when a package manager has the tool.

### Scripts

- Every script must be **idempotent**, meaning safe to run again: check before
  you clone, create or install.
- Bash: start with `#!/usr/bin/env bash` and `set -euo pipefail`, quote every
  variable, and pass `shellcheck`. Use `|| true`, not `| true`.
- Bash must run on macOS's default bash 3.2 and BSD tools. Avoid GNU-only flags
  such as `sed -i` without a suffix argument and `readlink -f`.
- Windows: write PowerShell scripts (`.ps1`), not batch files, and do not
  assume bash exists. Setup scripts in `.chezmoiscripts/windows/` must run on
  Windows PowerShell 5.1, because PowerShell 7 is not installed yet on a fresh
  machine. The shared profile must work in both 5.1 and 7.
- Number scripts (`10-packages`, `20-fonts`, ...) when their order matters.

## Validating changes

Run whichever of these apply before you say a change is done:

```sh
chezmoi doctor                                   # check the setup
chezmoi diff                                     # what would change in ~
chezmoi execute-template < home/dot_zshrc.tmpl   # render one template
chezmoi apply --dry-run --verbose                # full preview, writes nothing
shellcheck home/.chezmoiscripts/**/*.sh*         # lint bash (render templates first)
```

If a change affects an OS you can't test on, say so plainly.

## Commits

- Write short, imperative commit messages that describe the change
  (for example "Add Brewfile for macOS packages", not "updates").
- Commit or push only when the user asks.
