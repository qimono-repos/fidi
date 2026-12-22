# Guix profile on PATH. Copied from ubuntu-len-yog-AMD64 and kept WSL-safe.

if [[ -d "$HOME/.config/guix/current/bin" ]]; then
  path=("$HOME/.config/guix/current/bin" $path)
  export PATH
fi

export GUIX_PROFILE="${GUIX_PROFILE:-$HOME/.guix-profile}"

if [[ -z "${GUIX_ENVIRONMENT:-}" ]]; then
  if [[ -r "$HOME/.config/guix/current/etc/profile" ]]; then
    source "$HOME/.config/guix/current/etc/profile"
  fi
  if [[ -r "$GUIX_PROFILE/etc/profile" ]]; then
    source "$GUIX_PROFILE/etc/profile"
  fi
fi

if [[ -d "$GUIX_PROFILE/lib/locale" ]]; then
  export GUIX_LOCPATH="${GUIX_LOCPATH:-$GUIX_PROFILE/lib/locale}"
fi
export LANG="${LANG:-en_US.UTF-8}"

if [[ -f "/etc/ssl/certs/ca-certificates.crt" ]]; then
  export SSL_CERT_FILE="${SSL_CERT_FILE:-/etc/ssl/certs/ca-certificates.crt}"
  export SSL_CERT_DIR="${SSL_CERT_DIR:-/etc/ssl/certs}"
  export GIT_SSL_CAINFO="${GIT_SSL_CAINFO:-/etc/ssl/certs/ca-certificates.crt}"
fi
