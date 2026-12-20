;; wsl-arch user profile (Guix = rank 1). Pinned by channels-lock.scm.
;;
;;   guix package -m <pack>/guix/manifest.scm
;;
;; CRITICAL: `guix package -m` installs EXACTLY this list (replaces the
;; profile). Keep it complete. Not here, on purpose:
;;   zsh         pacman (login shell must live in /usr/bin, /etc/shells)
;;   oh-my-posh  Nix shell-tools (Guix does not package it)
;;   Flutter, Android SDK, babashka: Nix devShell (../nix/flake.nix)

(use-modules (guix transformations))

;; Git must carry the 2026-11-10 security fixes (scripts/git-pq). The pinned
;; Guix revision ships 2.55.0, so build the patched release of the same
;; series from the same recipe. Guix checks the upstream tarball signature
;; against the Git maintainer key in ~/.config/guix/gpg/trustedkeys.kbx
;; (import it as scripts/git-pq/git-quantum-ready.sh does). Drop this when
;; channels-lock.scm moves to a Guix whose git is 2.55.1 or newer.
(define git-with-security-fixes
  (options->transformation '((with-version . "git=2.55.1"))))

(concatenate-manifests
 (list
  (packages->manifest
   (list (git-with-security-fixes (specification->package "git"))))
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

    ;; LazyVim needs git (above, patched), ripgrep, fd, fzf, a C compiler
    ;; (treesitter) and the tree-sitter CLI
    "ripgrep"
    "fd"
    "fzf"
    "gcc-toolchain"
    "tree-sitter-cli"

    ;; GitHub CLI: login, SSH key upload and pull requests. Git itself stays
    ;; SSH only, pinned to ML-KEM (scripts/git-pq).
    "github-cli"

    ;; Dotfiles + daily CLI (fleet parity)
    "stow"
    "fastfetch"
    "bat"
    "tree"
    "htop"
    "tmux"

    ;; Basics so Guix programs find locales and certs on the foreign distro
    "glibc-locales"
    "nss-certs"))))
