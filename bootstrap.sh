#!/usr/bin/env bash
#
# Take a freshly cloned copy of this repo to a configured machine.
#
# Safe to re-run, and re-running is how you apply changes after a `git pull`.

set -euo pipefail

readonly homebrew_installer="https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh"

# Third-party agent skills: installed, not tracked (ADR 0013). Each entry is a source
# followed by the skills to take from it.
readonly agent_skills=(
  "raine/workmux coordinator merge rebase workmux worktree"
  "yoshiko-pg/difit *"
  "mattpocock/skills grilling handoff retro"
)

# Stow reads .stowrc from the current directory, so run from the repo root
repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$repo_root"

# === Helper functions ===

say() {
  printf '\n==> %s\n' "$1"
}

warn() {
  printf 'bootstrap: warning: %s\n' "$1" >&2
}

die() {
  printf 'bootstrap: %s\n' "$1" >&2
  exit 1
}

# A login shell that has never sourced Homebrew's shellenv does not have brew on
# PATH, so `command -v brew` failing does not mean it is missing.
# Apple Silicon installs in /opt/homebrew; Intel in /usr/local.
load_homebrew() {
  local prefix
  for prefix in /opt/homebrew /usr/local; do
    if [[ -x "$prefix/bin/brew" ]]; then
      eval "$("$prefix/bin/brew" shellenv bash)"
      return 0
    fi
  done
  return 1
}

install_homebrew() {
  local reply
  echo "Homebrew is not installed (required)"
  echo "Installer: $homebrew_installer"
  read -r -p "Install Homebrew now? [y/N] " reply || reply=""
  if ! [[ "$reply" =~ ^[Yy]([Ee][Ss])?$ ]]; then
    die "Homebrew is required. Install it and re-run."
  fi
  /bin/bash -c "$(curl -fsSL "$homebrew_installer")"
}

# Set up login shell (fish) in /etc/shells and chsh to use it by default.
set_login_shell() {
  local name="$1" path current

  path="$(command -v "$name" || true)"
  [[ -n "$path" ]] || die "$name is not on PATH after brew bundle."

  if grep -qxF "$path" /etc/shells; then
    echo "$path already in /etc/shells"
  else
    echo "Adding $path to /etc/shells (sudo)"
    printf '%s\n' "$path" | sudo tee -a /etc/shells >/dev/null
  fi

  current="$(dscl . -read "/Users/$USER" UserShell | awk '{print $2}')"
  if [[ "$current" == "$path" ]]; then
    echo "Login shell already $path"
  else
    echo "Changing login shell from $current to $path (sudo)"
    sudo chsh -s "$path" "$USER"
  fi
}

# Claude Code app owns and frequently writes ~/.claude/settings.json
# (whenever you change model or effort, for example).
# Since the dotfiles can't own it fully and stow it, we'll merge our base settings.
merge_claude_settings() {
  local base="$repo_root/claude/settings-base.json"
  local live="$HOME/.claude/settings.json"
  local tmp

  mkdir -p "$(dirname "$live")"
  [[ -f "$live" ]] || echo '{}' >"$live"

  # Right-hand side wins, so the tracked wiring overrides a stale value in place.
  tmp="$(mktemp)"
  jq -s '.[0] * .[1]' "$live" "$base" >"$tmp"
  mv "$tmp" "$live"
  echo "Merged $(basename "$base") into $live"
}

# fnm installs no node of its own, and npx needs one. Default to the latest LTS, but
# never move a default that is already set.
ensure_default_node() {
  if fnm exec --using=default node --version >/dev/null 2>&1; then
    echo "Default node $(fnm exec --using=default node --version)"
  else
    fnm install --lts --progress never
  fi
}

# `workmux setup --skills` refuses to run without a TTY, so both go through `skills`.
install_agent_skills() {
  local entry fields
  for entry in "${agent_skills[@]}"; do
    read -r -a fields <<<"$entry"
    DISABLE_TELEMETRY=1 fnm exec --using=default npx --yes skills add "${fields[0]}" \
      --global --agent claude-code --skill "${fields[@]:1}" --yes
  done
}

# === Bootstrap steps ===

say "Homebrew"
if ! command -v brew >/dev/null 2>&1 && ! load_homebrew; then
  install_homebrew
  load_homebrew || die "Homebrew installed, but no brew in /opt/homebrew or /usr/local."
fi
brew --version

say "Dependencies"
brew bundle --file=Brewfile

say "Login shell"
set_login_shell fish

# Top-level directories are assumed to be stow packages:
# - dot-directories excluded via `*/` glob
# - non-stow directories exclude themselves with `.stow-local-ignore` file
say "Packages"
packages=()
for dir in */; do
  packages+=("${dir%/}")
done
if [[ ${#packages[@]} -eq 0 ]]; then
  die "No stow packages found in $repo_root."
fi

# Invoke stow once over all packages:
# - stow plans every package before touching anything, making the operation atomic
# - a conflict anywhere returns the error instead of leaving a partial install
echo "Stowing: ${packages[*]}"
if ! stow --restow "${packages[@]}"; then
  die "Stow changed nothing. Move the file it named above aside, then re-run."
fi

# Git reads ~/.gitconfig after ~/.config/git/config, so a leftover one silently
# overrides the stowed settings (a stale signingkey breaks every commit).
if [[ -e "$HOME/.gitconfig" ]]; then
  warn "A leftover ~/.gitconfig overrides the stowed git config. Move it aside."
fi

say "Claude Code settings"
merge_claude_settings

say "Node"
ensure_default_node

say "Agent skills"
install_agent_skills

say "Git hooks"
pre-commit install

if [[ "$(uname -s)" == "Darwin" ]]; then
  ./bootstrap-macos.sh
fi

say "Done"
echo "Set the values this repo deliberately does not carry — see README.md."
