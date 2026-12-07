#!/usr/bin/env bash
# Make zsh the login shell (runs once per machine).

set -euo pipefail

zsh_path="$(command -v zsh)"
current="$(getent passwd "$USER" | cut -d: -f7)"
if [ "$current" != "$zsh_path" ]; then
  echo "Changing default shell to $zsh_path..."
  sudo usermod --shell "$zsh_path" "$USER"
fi
