# vscode/: editor setup for this repo

Intent: make the VS Code setup for FIDI work reproducible and committed,
instead of each person clicking extensions together by hand.

This folder has no dot on purpose. `.vscode/` (VS Code's own per-folder
settings) stays ignored in `.gitignore`: it is local to each machine. What
we want to share lives here and is applied by script.

## How: a VS Code profile per project

A **profile** is a named set of extensions and settings. Extensions installed
in the `ZUMI` profile are active only in windows opened with that profile; the
Default profile and its many extensions are not touched. This is the CLI way
to get "extensions enabled at workspace level". (VS Code's other mechanism,
`.vscode/extensions.json` "recommendations", only suggests extensions, and
enabling an extension per workspace is only possible by hand in the UI.)

| File | What |
|---|---|
| `extensions.txt` | the extensions of the ZUMI profile, one ID per line |
| `settings.json` | the profile's settings: look, layout, Vim |
| `keybindings.json` | the profile's keybindings (Vim and Calva reconciliation) |
| `install-profile.sh` | macOS / Linux: create or update the profile |
| `install-profile.ps1` | Windows PowerShell: the same |

Extensions: Vim, Dart and Flutter (run on the watch, hot reload, device
picker), Calva (Clojure / ClojureDart), and the look: theme Vega, file-icons,
fluent-icons.

The scripts overwrite the profile's `settings.json` and `keybindings.json`
with the ones here. Change settings here, not in the VS Code UI (or copy UI
changes back here), so they stay committed.

## Vim and Calva

Qimono uses Vim keybindings wherever possible (VSCodeVim). Vim and Calva both
want some keys; the rule is: **Esc, Ctrl+I and Ctrl+A belong to Vim, the other
clashing keys to Calva.**

| Key | Goes to | Calva command | Instead |
|---|---|---|---|
| Esc | Vim | `calva.clearInlineResults` | Shift+Esc clears inline results |
| Ctrl+W | Calva | expand selection | Vim window commands: use VS Code's own |
| Ctrl+K | Calva | paredit kill right | |
| Ctrl+I | Vim | indent (`calva-fmt.tabIndent`) | Ctrl+Shift+I indents (Calva) |
| Ctrl+J | Calva | join lines in the REPL input | |

Ctrl+R stays with Vim (redo); Calva uses it only in the REPL input. Ctrl+A
(Vim: increment number) has no Calva binding, so it is Vim's too.

## Layout and look

Copied from the Default profile on the Mac mini: theme Vega, side bar (file
explorer) on the right, no minimap, no breadcrumbs, word wrap, font
Caskaydia Cove Nerd Font 15, auto save. The font must be installed on the
machine; it is not an extension.

On macOS, holding hjkl repeats only after turning off the accent pop-up for
VS Code (once per machine):

```sh
defaults write com.microsoft.VSCode ApplePressAndHoldEnabled -bool false
```

## Use

Once, and again after `extensions.txt` changes:

```sh
vscode/install-profile.sh          # macOS / Linux
```

```powershell
vscode\install-profile.ps1         # Windows
```

The `code` CLI cannot create a profile without opening a folder in it, so the
first run opens `android/` in a new window with the ZUMI profile.

Every day, open VS Code from inside the dev shell, so Flutter and adb are
found:

```sh
cd ~/source/repos/qimono-repos/fidi/android
nix develop
code --profile ZUMI .
```

Quit VS Code fully first (Cmd+Q): a running instance does not pick up the
shell's environment.

## Notes

- The Flutter extension shows a device in the status bar only when a Flutter
  project (`pubspec.yaml`) is open. Until then, use `flutter devices` in the
  terminal.
- Reinstalling VS Code is not needed for any of this.
