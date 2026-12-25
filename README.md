# dotfiles

Personal dotfiles for macOS, Linux (Arch + Hyprland, Ubuntu) and Windows,
managed with [chezmoi](https://www.chezmoi.io).

> Migration in progress: macOS and Windows are done; Ubuntu is written but
> untested. See `AGENTS.md` for the current state.

## Set up a machine

Install `git` and `chezmoi`, then initialize:

- **macOS:** `brew install git chezmoi`
- **Windows (PowerShell):** `winget install Git.Git twpayne.chezmoi` (open a new terminal afterwards so both are on `PATH`)
- **Arch Linux:** `sudo pacman -Syu git chezmoi`
- **Ubuntu:** `sudo apt update && sudo apt install -y git curl` and `sh -c "$(curl -fsLS get.chezmoi.io)"`

```sh
# If this repo is already cloned to ~/dotfiles:
chezmoi init --source ~/dotfiles

# Or clone and set up in one go (clones to ~/.local/share/chezmoi):
chezmoi init <github-user>/dotfiles
```

`init` asks a few questions once per machine (git name and email, SSH signing
key, work machine or not) and saves the answers in
`~/.config/chezmoi/chezmoi.toml`, outside this repo.

Then preview and apply:

```sh
chezmoi diff     # see what would change in your home folder
chezmoi apply    # write the files
```

### Arch Linux (Hyprland) notes

See [manual/arch.md](manual/arch.md) for Arch-specific manual setup steps
(Antigravity Desktop AppImage, Claude Desktop via AUR, rotated/misaligned
landscape display workaround, `linux-lts` UKI setup, Japanese input, and
Hyprland shortcuts).

### Windows notes

- winget comes with "App Installer" from the Microsoft Store. Update it first
  if `winget` is missing.
- Run the setup commands above in PowerShell. chezmoi runs its own setup scripts
  with `-ExecutionPolicy Bypass`, but PowerShell only loads your profile if
  local scripts are allowed:
  `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`.
- **Git over SSH:** `chezmoi apply` sets
  `core.sshCommand = C:/Windows/System32/OpenSSH/ssh.exe` (along with
  `symlinks`, `fscache`, and `fsmonitor`) in `~/.gitconfig` so Git uses Windows'
  native OpenSSH and `ssh-agent` (or 1Password SSH agent) instead of Git for
  Windows' bundled MSYS2 `ssh`. If you clone over SSH *before* running
  `chezmoi apply`, run
  `git config --global core.sshCommand "C:/Windows/System32/OpenSSH/ssh.exe"`
  first (or clone via HTTPS, then apply).
- **Packages:** Common tools come from `packages/winget.txt`; work-only tools in
  `packages/winget-work.txt` are installed when `is_work_machine` is `true`, and
  personal-only apps in `packages/winget-personal.txt` (such as Antigravity)
  when `is_work_machine` is `false`.
- **Windows Terminal:** Pick the new **"PowerShell (dotfiles)"** profile
  (PowerShell 7, JetBrainsMono Nerd Font, Catppuccin Mocha) and make it the
  default in Settings to enable PSReadLine inline autosuggestions and `fzf`
  keybindings.

## Remote servers

For servers where chezmoi is too much, copy the standalone `remote/zshrc`. It
needs only zsh. Back up the server's own file first, and put settings for that
machine in `~/.zshrc.local`.

```sh
ssh HOST 'cp -n ~/.zshrc ~/.zshrc.orig'
scp remote/zshrc HOST:.zshrc
```

## Everyday use

```sh
chezmoi edit ~/.zshrc   # edit the source file in this repo
chezmoi diff            # preview
chezmoi apply           # write changes to ~
chezmoi update          # git pull this repo, then apply
chezmoi re-add          # copy changes made directly in ~ back into the repo (non-template files)
```

## Layout

- `home/`: everything chezmoi manages (see `.chezmoiroot`). `dot_zshrc.tmpl`
  becomes `~/.zshrc`; `.tmpl` files can differ per OS.
- `AGENTS.md`: instructions for AI coding agents (Claude Code, Antigravity).
- `manual/`: per-OS manual setup and hardware workaround guides (see
  [manual/README.md](manual/README.md)).
- `packages/`: package and plugin lists (`Brewfile` for macOS, `pacman*.txt`
  for Arch Linux, `apt*.txt` and `snap*.txt` for Ubuntu, `winget*.txt` for
  Windows, and `claude-plugins.txt` for Claude Code / Antigravity plugins),
  installed by the scripts in `home/.chezmoiscripts/`.
