;; wsl-arch user profile (Guix = rank 1). Pinned by channels-lock.scm.
;;
;;   guix package -m <pack>/guix/manifest.scm
;;
;; CRITICAL: `guix package -m` installs EXACTLY this list (replaces the
;; profile). Keep it complete. Not here, on purpose:
;;   zsh         pacman (login shell must live in /usr/bin, /etc/shells)
;;   oh-my-posh  Nix shell-tools (Guix does not package it)
;;   Flutter, Android SDK, babashka: Nix devShell (../nix/flake.nix)

(specifications->manifest
 (list
  ;; Java, fleet policy: major 25 (ubuntu/README_JAVA_FOR_MOBILE.md).
  ;; Mirrors the frozen Windows reference JBR 25.0.3 by major version.
  "openjdk@25:jdk"

  ;; Clojure: language + official CLI (clj / clojure, deps.edn)
  "clojure"
  "clojure-tools"

  ;; Editors (same set as the Linux packs): LazyVim on Neovim, Evil Emacs
  "neovim"
  "emacs"
  "emacs-evil"

  ;; LazyVim needs: git, ripgrep, fd, fzf, a C compiler (treesitter), tree-sitter CLI
  "git"
  "ripgrep"
  "fd"
  "fzf"
  "gcc-toolchain"
  "tree-sitter-cli"

  ;; Dotfiles + daily CLI (fleet parity)
  "stow"
  "fastfetch"
  "bat"
  "tree"
  "htop"
  "tmux"

  ;; Basics so Guix programs find locales and certs on the foreign distro
  "glibc-locales"
  "nss-certs"))
