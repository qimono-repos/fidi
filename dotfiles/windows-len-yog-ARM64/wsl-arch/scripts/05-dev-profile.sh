#!/usr/bin/env bash
# 05-dev-profile.sh: user-level dev environment (run as the dev user, NOT root).
#
#   wsl -d arch --exec bash /mnt/c/.../wsl-arch/scripts/05-dev-profile.sh
#
#  Guix (rank 1): pinned by guix/channels-lock.scm, profile = guix/manifest.scm
#                 -> JDK, Clojure, Neovim, Emacs (Evil), CLI tools.
#                 `guix package -m` REPLACES the profile: keep manifest.scm complete.
#  Nix  (rank 5): pinned by nix/flake.lock -> Flutter, Android SDK, babashka,
#                 box64, Chromium (devShell), oh-my-posh (shell-tools).
#                 Both GC-rooted under ~/.local/state/qimono.
#  Dotfiles:      stow-source/{shell,nvim,emacs} -> $HOME (zsh login shell,
#                 Oh My Posh Catppuccin, LazyVim, Evil Emacs). qdev lives in
#                 ~/.zshrc.d/50-qdev.zsh.
set -euo pipefail
[[ "$(id -u)" -ne 0 ]] || { echo "run as the dev user, not root" >&2; exit 1; }

pack="$(cd "$(dirname "$0")/.." && pwd)"
state="$HOME/.local/state/qimono"
export PATH="$HOME/.guix-profile/bin:/nix/var/nix/profiles/default/bin:/usr/local/bin:$PATH"

echo "[1/6] guix pull to the pinned channels (channels-lock.scm)"
guix pull -C "$pack/guix/channels-lock.scm"
hash -r
GUIX="$HOME/.config/guix/current/bin/guix"
"$GUIX" describe

echo "[2/6] guix profile from manifest.scm"
"$GUIX" package -m "$pack/guix/manifest.scm"
# Search paths (EMACSLOADPATH for Evil, GUIX_LOCPATH, ...), as 10-guix.zsh does.
# (etc/profile reads unset variables such as TREE_SITTER_GRAMMAR_PATH: no -u.)
set +u; GUIX_PROFILE="$HOME/.guix-profile"; source "$GUIX_PROFILE/etc/profile"; set -u
hash -r

echo "[3/6] nix devShell + shell-tools (GC-rooted)"
mkdir -p "$state"
nix develop "$pack/nix" --profile "$state/devshell" \
  -c bash -c 'flutter --version | head -1; bb --version'
nix build --no-link --profile "$state/shell-tools" "$pack/nix#shell-tools"
"$state/shell-tools/bin/oh-my-posh" --version

echo "[4/6] dotfiles via stow (shell, nvim, emacs)"
# Remove the pre-zsh bash integration from the first version of this pack.
rm -f "$HOME/.bashrc.d/50-qimono-dev.sh"
rmdir "$HOME/.bashrc.d" 2>/dev/null || true
if [[ -f "$HOME/.bashrc" ]]; then
  sed -i '\|for f in "$HOME"/.bashrc.d/\*.sh; do|d' "$HOME/.bashrc"
fi
# Guix perl (stow) needs the Guix locales.
export GUIX_LOCPATH="$HOME/.guix-profile/lib/locale"
# A plain file in the way (e.g. zsh's first-run "Created by newuser" .zshrc)
# makes stow abort. Move such files aside, never delete them.
stamp="$(date +%Y%m%d%H%M%S)"
for pkg in shell nvim emacs; do
  (cd "$pack/stow-source/$pkg" && find . -type f) | while read -r rel; do
    t="$HOME/${rel#./}"
    if [[ -e "$t" && ! -L "$t" ]]; then
      mv "$t" "$t.pre-qimono-$stamp"
      echo "    moved aside: $t -> $t.pre-qimono-$stamp"
    fi
  done
done
stow -d "$pack/stow-source" -t "$HOME" --restow --no-folding shell nvim emacs

echo "[5/6] LazyVim plugins at the versions in lazy-lock.json"
# Guix git has no built-in CA path; use Arch's bundle (same as 10-guix.zsh).
export SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt
export SSL_CERT_DIR=/etc/ssl/certs
export GIT_SSL_CAINFO=/etc/ssl/certs/ca-certificates.crt
# lazy.lua waits for a key on clone failure: no stdin, and a hard time limit.
timeout 1200 nvim --headless "+Lazy! restore" +qa </dev/null
echo "    nvim: $(nvim --version | head -1)"

echo "[6/6] Emacs loads init.el with Evil"
emacs --batch -l "$HOME/.config/emacs/init.el" \
  --eval '(princ (format "    emacs %s, evil-mode %s\n" emacs-version evil-mode))'

echo "done. Open a new shell (zsh + Oh My Posh), then: qdev"
