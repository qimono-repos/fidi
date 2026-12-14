#!/usr/bin/env bash
# container-machine-create.sh — build an Arch Linux ARM + systemd image and
# create the persistent dev machine (`qi-dev`). 2027 protocol: Arch-on-container
# is the default Linux landing zone; Guix is installed INSIDE this machine
# (Guix has no native macOS port).
#
# Container-machine contract: systemd must be a REAL init at /sbin/init
# (upstream Arch/amd64-only images or no-init images FAIL as machine bases).
# On Apple Silicon the official `archlinux` image is amd64-only, so we use the
# multi-arch `menci/archlinuxarm` base (Arch Linux ARM). For a trust-hardened
# build, swap in the official Arch Linux ARM aarch64 tarball (FROM scratch +
# verified ADD) — see the Dockerfile header.
#
# Idempotent: rebuild image first on re-runs (`container build` is cache aware).
# Usage: ./container-machine-create.sh [--dry-run] [--name=qi-dev]
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

DRY_RUN=0
NAME="qi-dev"
IMAGE="qimono/arch-qi:latest"
BASE_IMAGE="menci/archlinuxarm:latest"
DOCKERFILE_DIR="${HOME}/.qimono/container-machine-arch"

for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1 ;;
    -h|--help) echo "usage: $0 [--dry-run] [--name=NAME]"; exit 0 ;;
    --name=*) NAME="${arg#--name=}" ;;
    *) echo "unknown arg: $arg" >&2; exit 2 ;;
  esac
done

ok()  { printf '  %-42s OK    %s\n' "$1" "$2"; }
bad() { printf '  %-42s MISS  %s\n' "$1" "$2"; }
warn(){ printf '  %-42s WAIT  %s\n' "$1" "$2"; }
plan(){ printf '  %-42s PLAN  %s\n' "$1" "$2"; }

echo "=== [darwin] create container machine '$NAME' ($IMAGE, Arch Linux ARM) ==="

if ! command -v container >/dev/null 2>&1; then
  bad "container CLI" "not on PATH — run ./scripts/install-container.sh first"
  exit 2
fi
ok "container CLI" "$(container --version 2>/dev/null | head -1)"

mkdir -p "$DOCKERFILE_DIR"
cat > "$DOCKERFILE_DIR/Dockerfile" <<EOF
# qimono/arch-qi — Arch Linux ARM WITH a real systemd init, so it can act as an
# Apple \`container machine\` base (see darwin/docs/apple-container.md).
# 2027 protocol: Arch-on-container is the default Linux landing zone; Guix is
# installed inside this machine (Guix has no native macOS port).
FROM ${BASE_IMAGE}

ENV container=container
ENV LC_ALL=C.UTF-8
ENV LANG=C.UTF-8

RUN pacman-key --init \\
 && ( pacman-key --populate archlinuxarm || pacman-key --populate archlinux ) \\
 && pacman -Syu --noconfirm --needed --disable-sandbox \\
      systemd systemd-sysvcompat \\
      sudo which curl wget git ca-certificates \\
      tar xz gzip bzip2 unzip \\
      less vim zsh procps-ng \\
 && rm -f /etc/machine-id \\
 && ln -sf /usr/lib/systemd/systemd /sbin/init \\
 && ( systemctl mask \\
      systemd-udevd.service systemd-udevd-kernel.socket \\
      systemd-udevd-control.socket systemd-firstboot.service \\
      systemd-tmpfiles-setup.service systemd-tmpfiles-setup-dev.service \\
      systemd-remount-fs.service || true ) \\
 && pacman -Scc --noconfirm

STOPSIGNAL SIGRTMIN+3

CMD ["/sbin/init"]
EOF
ok "Dockerfile" "$DOCKERFILE_DIR/Dockerfile (Arch Linux ARM, systemd at /sbin/init)"

if (( DRY_RUN )); then
  plan "build"   "container build --platform linux/arm64 -t $IMAGE $DOCKERFILE_DIR"
  plan "machine" "container machine create $IMAGE --name $NAME && container machine set-default $NAME"
  plan "enter"   "container machine run -n $NAME -- bash"
  exit 0
fi

# ---- build the image (pacman 7's Landlock sandbox can't run in the builder) --
echo "==> container build --platform linux/arm64 -t $IMAGE"
if container build --platform linux/arm64 -f "$DOCKERFILE_DIR/Dockerfile" -t "$IMAGE" "$DOCKERFILE_DIR"; then
  ok "build" "$IMAGE"
else
  warn "build" "failed — Rosetta 2 must be installed to BUILD; check 'container build --help'"
  exit 1
fi

# ---- create the machine (stateful; recreate, don't migrate) -----------------
if container machine list 2>/dev/null | grep -q "$NAME"; then
  ok "machine $NAME" "already exists:"
  container machine list | grep -E "NAME|$NAME" || true
else
  echo "==> container machine create $IMAGE --name $NAME"
  container machine create "$IMAGE" --name "$NAME"
  container machine set-default "$NAME" >/dev/null 2>&1 || true
  ok "machine $NAME" "created (Arch Linux ARM; mirrors your macOS \$HOME via VirtioFS)"
fi

echo
echo "Next:"
echo "  ./scripts/gen-guix-in-container.sh               # write Guix bootstrap into \$HOME"
echo "  container machine run -n $NAME -- bash           # enter Arch"
echo "  sudo bash ~/.qimono/guix-system-install.sh       # bootstrap Guix inside"
