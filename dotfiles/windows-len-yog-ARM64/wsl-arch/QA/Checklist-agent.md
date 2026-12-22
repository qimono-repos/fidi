# QA: Agent checklist (wsl-arch)

Anti false-victory: record **evidence** (real command output), not intent.
Run from Windows PowerShell; `$env:WSL_UTF8=1` keeps wsl.exe output readable.

## Box

- [ ] `wsl -l -v` lists `arch`, VERSION 2
- [ ] `wsl -d arch --exec uname -m` → `aarch64`
- [ ] `wsl -d arch --exec bash -lc 'whoami; ps -p1 -o comm='` → `qi`, `systemd`
- [ ] `wsl -d arch --exec bash -lc 'echo $PATH'` has **no** `/mnt/c` entries (sealed)
- [ ] `wsl -d arch --exec bash -lc 'command -v java flutter adb'` before `qdev` → only `java` (Guix)
- [ ] `ip -4 -br a show eth0` has an address; `curl -sI https://guix.gnu.org` → 200
- [ ] `systemctl is-enabled systemd-networkd systemd-resolved` → `masked`

## Guix (rank 1)

- [ ] `systemctl is-active guix-daemon` → active
- [ ] `guix describe` commit == `guix/channels-lock.scm` commit
- [ ] `java -version` / `javac -version` → Guix store path, version as in README
- [ ] `clojure -M -e '(println (clojure-version))'` prints a version

## Nix (rank 5)

- [ ] `systemctl is-active nix-daemon.socket` → active (daemon is socket-activated)
- [ ] `nix flake metadata <pack>/nix` nixpkgs URL == `flake.lock`
- [ ] `qdev -c flutter --version` → 3.50.x
- [ ] `qdev -c bb --version`
- [ ] `cat /proc/sys/fs/binfmt_misc/x86_64` → enabled, interpreter `/nix/var/nix/profiles/qimono-box64/bin/box64`
- [ ] `qdev -c bash -c '$ANDROID_HOME/build-tools/36.0.0/aapt2 version'` (x86_64 via box64)

## Flutter targets (in ~/src, not /mnt/c)

- [ ] `flutter create hello_qi && cd hello_qi`
- [ ] `flutter build linux --release` → aarch64 ELF bundle
- [ ] `flutter build web`
- [ ] `flutter build apk --debug` and `--release` → `build/app/outputs/flutter-apk/*.apk`
- [ ] `flutter doctor -v` saved as evidence

## Git

- [ ] `bash dotfiles/scripts/git-pq/git-quantum-ready.sh --check-only` → all PASS (git 2.55.1+, ssh 10+, ML-KEM with github.com)
- [ ] `ssh -T git@github.com` → `Hi <user>!`
- [ ] `git config --global user.email` → `claude@qimono.vip`

## Frozen / untouched

- [ ] Windows `java -version` still JBR 25.0.3 (this pack never touches it)

## Shell and editors

- [ ] `getent passwd qi | cut -d: -f7` → `/usr/bin/zsh`
- [ ] `wsl` from `C:\Users\qi` opens in `/home/qi` (05-start-home)
- [ ] new shell: Oh My Posh Catppuccin prompt, `oh-my-posh --version`
- [ ] `ls -l ~/.zshrc ~/.config/nvim ~/.config/emacs` → stow links into the **ext4** clone `~/source/repos/qimono-repos/dotfiles/.../wsl-arch/stow-source`; `find ~ -lname '*mnt/c*'` prints nothing
- [ ] new shell: `echo $QIMONO_WSL_PACK` → the ext4 pack, not `/mnt/c`
- [ ] `nvim --headless "+Lazy! restore" +qa` exits 0; `nvim --version` from Guix
- [ ] `emacs --batch -l ~/.config/emacs/init.el --eval '(princ evil-mode)'` → `t`
- [ ] `type qdev` → shell function
