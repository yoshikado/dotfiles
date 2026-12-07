# dotfiles

Personal dotfiles for macOS, Linux (Ubuntu) and Windows, managed with
[chezmoi](https://www.chezmoi.io).

> Migration in progress: macOS is done, Ubuntu is written but untested, and
> Windows is still to come. See `AGENTS.md` for the current state.

## Set up a machine

Install chezmoi (`brew install chezmoi`, `winget install twpayne.chezmoi`, or
`sh -c "$(curl -fsLS get.chezmoi.io)"`), then:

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
- `packages/`: package lists per OS (`Brewfile` for macOS, `apt*.txt` and
  `snap*.txt` for Ubuntu), installed by the scripts in `home/.chezmoiscripts/`.
