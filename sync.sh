#!/usr/bin/env bash
set -e

DOTFILES="$HOME/dotfiles"

mkdir -p ~/.config

link() {
  # back up real files/folders so nothing is lost
  if [ -e "$2" ] && [ ! -L "$2" ]; then
    mv "$2" "$2.bak"
  fi
  ln -sfn "$1" "$2"
}

link "$DOTFILES/vim"       ~/.vim
link "$DOTFILES/helix"     ~/.config/helix
link "$DOTFILES/nvim"      ~/.config/nvim
link "$DOTFILES/zellij"    ~/.config/zellij
link "$DOTFILES/alacritty" ~/.config/alacritty

link "$DOTFILES/starship.toml" ~/.config/starship.toml
link "$DOTFILES/zshrc.zsh"     ~/.zshrc
link "$DOTFILES/bashrc"        ~/.bashrc
link "$DOTFILES/tmux.conf"     ~/.tmux.conf

link "$DOTFILES/wallpapers" ~/.background-image

test -r "${HOME}/.config/opencode" && {
  link "$DOTFILES/txt/AGENTS.md" ~/.config/opencode/AGENTS.md
  link "$DOTFILES/opencode.jsonc" ~/.config/opencode/opencode.jsonc
  mkdir -p ~/.config/opencode/agents
  link "$DOTFILES/txt/ask.md" ~/.config/opencode/agents/ask.md
}

# Mac-specific
if [[ "$OSTYPE" == "darwin"* ]]; then
  link ~/SynologyDrive/Obsidian ~/notes
fi
