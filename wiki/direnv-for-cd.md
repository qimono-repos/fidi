# direnv: enter a dev shell by `cd`

Reference only. The snippets below have not been tested.

## Why `cd android` alone gives no `flutter`

Flutter is not installed globally on the machine. It exists only inside the
dev shell that `android/flake.nix` declares, so you enter that shell first:

```sh
cd ~/source/repos/qimono-repos/fidi/android
nix develop          # starts a sub-shell, prints "ZUMI shell: Flutter …"
flutter --version    # works now
exit                 # leaves the shell; flutter is gone again
```

`android/.envrc` (one line: `use flake`) is what makes a plain `cd` enough,
but only when **direnv** is installed and hooked into your shell. direnv runs
a folder's `.envrc` when you enter it and undoes it when you leave.
**nix-direnv** makes `use flake` fast by caching the shell.

Without direnv, `.envrc` does nothing and `nix develop` is the only way in.

## macOS (zsh)

Install:

```sh
nix profile install nixpkgs#direnv nixpkgs#nix-direnv
# or: brew install direnv nix-direnv
```

Add to the end of `~/.zshrc`:

```sh
# direnv: load a folder's .envrc on cd
eval "$(direnv hook zsh)"
```

Tell direnv to use nix-direnv, in `~/.config/direnv/direnvrc`:

```sh
# path for a Nix profile install; with Homebrew use
# $(brew --prefix)/share/nix-direnv/direnvrc
source "$HOME/.nix-profile/share/nix-direnv/direnvrc"
```

Then, once per folder (and again whenever `.envrc` changes):

```sh
cd ~/source/repos/qimono-repos/fidi/android
direnv allow
```

From then on, `cd android` loads Flutter and `cd ..` unloads it.

## Windows (PowerShell)

Nix does not run natively on Windows, so the flake itself needs WSL. Two
options:

**Inside WSL (recommended for the flake):** install Nix and direnv in the WSL
distro and use the bash or zsh hook as above
(`eval "$(direnv hook bash)"` in `~/.bashrc`).

**Native PowerShell** (direnv works, but `use flake` needs Nix, so only for
`.envrc` files that do not use Nix):

```powershell
winget install direnv.direnv
```

Add to your PowerShell profile (`notepad $PROFILE`):

```powershell
# direnv: load a folder's .envrc on cd
Invoke-Expression "$(direnv hook pwsh)"
```

Then, once per folder:

```powershell
cd $HOME\source\repos\qimono-repos\fidi\android
direnv allow
```
