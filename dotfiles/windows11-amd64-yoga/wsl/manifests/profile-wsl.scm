;; Guix user profile for Arch WSL on the AMD64 Yoga.
;; Apply with: guix package -m windows11-amd64-yoga/wsl/manifests/profile-wsl.scm
;; A manifest replaces the profile. Keep this list complete.
;; Desktop browsers, KDE Connect, and Flatpak stay on the Ubuntu packs.

(specifications->manifest
 (list
  "zsh"
  "neovim"
  "emacs"
  "emacs-evil"
  "git"
  "ripgrep"
  "fd"
  "fzf"
  "tree"
  "htop"
  "tmux"
  "fastfetch"
  "bat"
  "stow"
  "python"
  "uv"
  "jupyter"
  "glibc-locales"
  "nss-certs"
  "gcc-toolchain"
  "pkg-config"
  "openssl"
  "zlib"
  "tree-sitter"
  "tree-sitter-cli"
  "fontconfig"
  "cmake"
  "ninja"
  "openblas"
  "rust"
  "rust:cargo"
  "openjdk@21:jdk"))
