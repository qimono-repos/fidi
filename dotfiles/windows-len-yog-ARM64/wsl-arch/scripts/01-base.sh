#!/usr/bin/env bash
# 01-base.sh: first boot of the Arch Linux ARM WSL distro (run as root).
#
#   wsl -d arch -u root -- bash /mnt/c/.../wsl-arch/scripts/01-base.sh [user]
#
# Idempotent. Does:
#   1. pacman keyring init (archlinuxarm keys)
#   2. drop the board kernel/firmware (WSL ships its own kernel)
#   3. full upgrade + minimal base tools (pacman = base system only)
#   4. locale en_US.UTF-8
#   5. create the dev user (wheel, passwordless sudo), remove the stock
#      `alarm` user (default password "alarm"), lock root
#   6. /etc/wsl.conf: systemd on, default user, Windows PATH NOT appended
#      (the box must not see Windows tools: reproducibility)
# Then from Windows: wsl --terminate arch
set -euo pipefail

USER_NAME="${1:-qi}"
[[ "$(id -u)" -eq 0 ]] || { echo "run as root" >&2; exit 1; }

echo "[1/6] pacman keyring"
if [[ ! -s /etc/pacman.d/gnupg/pubring.gpg ]]; then
  pacman-key --init
fi
pacman-key --populate archlinuxarm

echo "[2/6] remove board kernel/firmware (not used under WSL)"
for p in linux-aarch64 linux-firmware linux-firmware-whence uboot-tools; do
  if pacman -Q "$p" >/dev/null 2>&1; then
    pacman -Rdd --noconfirm "$p" || true
  fi
done

echo "[3/6] upgrade + base tools"
pacman -Syu --noconfirm
pacman -S --needed --noconfirm \
  base-devel sudo git curl wget gnupg xz unzip zip which man-db less \
  openssh vim tar rsync ca-certificates zsh

echo "[4/6] locale"
sed -i 's/^#en_US.UTF-8 UTF-8/en_US.UTF-8 UTF-8/' /etc/locale.gen
locale-gen
echo 'LANG=en_US.UTF-8' > /etc/locale.conf

echo "[5/6] users"
if id alarm >/dev/null 2>&1; then
  userdel -r alarm 2>/dev/null || userdel alarm
fi
if ! id "$USER_NAME" >/dev/null 2>&1; then
  useradd -m -G wheel -s /usr/bin/zsh "$USER_NAME"
fi
# zsh is the login shell (fleet parity); config comes from stow in 05.
chsh -s /usr/bin/zsh "$USER_NAME" >/dev/null
passwd -l root >/dev/null
# Bootstrap rule only: written once. If you later switch to password sudo
# (`sudo passwd qi`, then `%wheel ALL=(ALL:ALL) ALL`), re-runs keep it.
if [[ ! -e /etc/sudoers.d/10-wheel ]]; then
  echo '%wheel ALL=(ALL:ALL) NOPASSWD: ALL' > /etc/sudoers.d/10-wheel
  chmod 0440 /etc/sudoers.d/10-wheel
fi
visudo -cf /etc/sudoers.d/10-wheel

echo "[5b] networking: WSL owns eth0 + resolv.conf"
# The ALARM board image enables systemd-networkd (DHCP on eth*) and
# systemd-resolved. Under WSL systemd boot they flush the IPv4 address WSL
# assigned and break DNS. Disable/mask both.
for u in systemd-networkd.service systemd-networkd.socket systemd-resolved.service; do
  systemctl disable "$u" >/dev/null 2>&1 || true
  systemctl mask "$u" >/dev/null 2>&1 || true
done
rm -f /etc/systemd/network/*.network
pacman -S --needed --noconfirm inetutils iproute2 iputils

echo "[6/6] /etc/wsl.conf"
cat > /etc/wsl.conf <<EOF
[boot]
systemd=true

[user]
default=${USER_NAME}

[interop]
# Keep the box sealed from Windows binaries (java, flutter, adb, ...).
appendWindowsPath=false

[network]
hostname=yin-arch
EOF

echo "done. From Windows: wsl --terminate arch ; then wsl -d arch"
