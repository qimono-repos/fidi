#!/usr/bin/env bash
# install-claude-code.sh: install Claude Code on a Qimono (TM) fleet machine.
#
# Twin of install-claude-code.ps1 (Windows). Written for bash 3.2 too
# (the /bin/bash that ships with macOS). Run as your normal user.
#
#   bash scripts/claude-code/install-claude-code.sh            # install or report
#   bash scripts/claude-code/install-claude-code.sh --upgrade  # upgrade if installed
#
# Per platform, always the "stable" channel (about a week behind latest,
# skips releases with major regressions):
#   macOS            Homebrew cask claude-code (no auto-update: upgrade by hand)
#   Debian / Ubuntu  Anthropic's signed apt repository, key fingerprint pinned
#                    below; the script stops if the key does not match
#   other Linux      Anthropic's native installer, stable channel
#                    (Arch/Omarchy from 2027 lands here)
#
# Fail fast: any check that does not pass stops the script.
# Login stays manual: run `claude` once and follow the browser prompt.

set -euo pipefail

# Claude Code release signing key (code.claude.com/docs/en/setup).
CLAUDE_KEY_FPR="31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE"
CLAUDE_KEY_URL="https://downloads.claude.ai/keys/claude-code.asc"
APT_LINE="deb [signed-by=/etc/apt/keyrings/claude-code.asc] https://downloads.claude.ai/claude-code/apt/stable stable main"

upgrade=0
case "${1:-}" in
    --upgrade) upgrade=1 ;;
    "") ;;
    *) echo "usage: $0 [--upgrade]" >&2; exit 2 ;;
esac

die() { echo "install-claude-code: $*" >&2; exit 1; }

if [ "$(id -u)" = "0" ]; then
    die "run as your normal user (the script uses sudo only where needed)"
fi

report() {
    echo
    claude --version
    claude doctor || true
    echo
    echo "Next: run 'claude' in a project folder and log in through the browser."
}

if command -v claude >/dev/null 2>&1 && [ "$upgrade" = "0" ]; then
    echo "Claude Code is already installed. Use --upgrade to update it."
    report
    exit 0
fi

case "$(uname -s)" in
    Darwin)
        command -v brew >/dev/null 2>&1 || die "Homebrew not found: install it first (https://brew.sh)"
        if [ "$upgrade" = "1" ] && brew list --cask claude-code >/dev/null 2>&1; then
            brew upgrade --cask claude-code || true
        else
            brew install --cask claude-code
        fi
        # Notarized and signed by Anthropic: check before first use.
        bin="$(command -v claude)"
        real="$(cd "$(dirname "$bin")" && pwd -P)/$(basename "$bin")"
        [ -L "$bin" ] && real="$(readlink "$bin")"
        codesign --verify --verbose "$real" 2>&1 | sed 's/^/codesign: /' || die "code signature check failed"
        ;;
    Linux)
        if command -v apt-get >/dev/null 2>&1; then
            command -v gpg >/dev/null 2>&1 || sudo apt-get install -y gnupg curl
            tmp="$(mktemp)"
            trap 'rm -f "$tmp"' EXIT
            curl -fsSL "$CLAUDE_KEY_URL" -o "$tmp"
            got="$(gpg --show-keys --with-colons "$tmp" | awk -F: '/^fpr:/ {print $10; exit}')"
            [ "$got" = "$CLAUDE_KEY_FPR" ] || die "signing key fingerprint mismatch: got '$got', want $CLAUDE_KEY_FPR"
            echo "ok: signing key fingerprint $got"
            sudo install -d -m 0755 /etc/apt/keyrings
            sudo install -m 0644 "$tmp" /etc/apt/keyrings/claude-code.asc
            echo "$APT_LINE" | sudo tee /etc/apt/sources.list.d/claude-code.list >/dev/null
            sudo apt-get update
            sudo apt-get install -y claude-code
        else
            curl -fsSL https://claude.ai/install.sh | bash -s stable
            case ":$PATH:" in
                *":$HOME/.local/bin:"*) ;;
                *) export PATH="$HOME/.local/bin:$PATH"
                   echo "note: add ~/.local/bin to PATH in your shell profile" ;;
            esac
        fi
        ;;
    *)
        die "unsupported system: $(uname -s)"
        ;;
esac

command -v claude >/dev/null 2>&1 || die "claude not on PATH after install; open a new shell and rerun"
report
