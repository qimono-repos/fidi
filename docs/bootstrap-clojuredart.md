# Bootstrap a ClojureDart app on a Wear OS watch, from zero

A step-by-step walkthrough for teammates, demos and video tutorials: from an
empty folder to **"Say Hello to Qimono"** on the screen of a physical Galaxy
Watch, written in ClojureDart. Every step says where to be, what to type,
what each part means, what success looks like, and what to check when it
does not work.

It was first done in `fidi/baza/` ("baza" is Esperanto for "basic"), the
scaffolding for ZUMI-011 (`specs/zumi/ZUMI-011-spike-watch.md`).

## The three pieces

- **Flutter**: Google's toolkit for app screens. A Flutter app is normally
  written in **Dart**; Flutter turns it into an Android app (APK).
- **ClojureDart**: lets you write that app in **Clojure**. It translates your
  `.cljd` files into Dart; Flutter takes it from there.
- **Clojure CLI** (`clj`): runs Clojure and reads the project file
  `deps.edn`. (Leiningen, the other Clojure build tool, uses `project.clj`
  instead; ClojureDart uses the CLI.)

So a ClojureDart app is an ordinary Flutter project, with your code in
`src/**/*.cljd` instead of `lib/**/*.dart`.

## Step 0: prerequisites

1. **The dev shell.** Flutter, Dart, the Android SDK, Java and Clojure come
   from the pinned Nix shell in `android/` (they are not installed
   globally):

   ```sh
   cd ~/source/repos/qimono-repos/fidi/android
   nix develop
   ```

   Success: a line `ZUMI shell: Flutter 3.x …, JDK 17, Clojure CLI …` and
   a `bash` prompt. Check with `flutter --version` and `clj --version`.

   Not working: `command not found: flutter` means you are not in the shell
   (see `docs/direnv-for-cd.md`). `could not find a flake.nix` means you ran
   `nix develop` in the wrong folder.

2. **The watch is paired** and wireless debugging is on: follow
   `docs/pair-wear-os-watch.md`. Check:

   ```sh
   flutter devices
   ```

   Success: a line like `SM R920 (wireless) (mobile) • adb-…._adb-tls-connect._tcp • android-arm • Android 16 (API 36)`.

   Not listed: wireless debugging turned itself off (turn it on again on
   the watch), the watch is on another Wi-Fi, or it went to sleep. Run
   `adb devices -l`; an `offline` line can be removed with
   `adb disconnect <ip>:<port>`.

3. **Free disk space: at least 8 GB.** Check with `df -h /` (column
   `Avail`). The first build downloads the NDK (about 3.2 GB while it
   unpacks) and fills the Gradle cache. With a full disk the failures are
   silent or confusing (`symlink error`, `do not know how to unpack`,
   `Failed to read or create install properties file`). For a new or
   reinstalled machine, plan more: the whole lab needs about 19 GB, and
   swap matters on small machines; see [machine-budget.md](machine-budget.md).

4. **Stay in the dev shell** for all the steps below. If `nix develop`
   fails, you are **not** in the shell (the prompt stays `%`); fix the
   error before going on.

## Step 1: make the project folder

```sh
cd ~/source/repos/qimono-repos/fidi
mkdir baza
cd baza
```

`mkdir` makes the folder, `cd` enters it. Use any name; folder and
namespace names below assume `baza`.

## Step 2: check that the ClojureDart template is still where we expect

ClojureDart publishes a ready-made `deps.edn` with each release on GitHub.
Projects move (to another host, another organisation), so first ask the
server whether the file is there, without downloading it:

```sh
curl --head --fail --location --silent --show-error \
  https://github.com/Tensegritics/ClojureDart/releases/latest/download/deps.latest.edn \
  | grep -i '^HTTP'
```

- `--head` asks only for the headers (a "ping" for one file).
- `--fail` makes a missing file an error instead of a saved error page.
- `--location` follows redirects: `latest` redirects to the newest release,
  which then redirects to GitHub's file storage.
- `--silent --show-error` hides the progress table but still shows errors.
- `grep -i '^HTTP'` keeps only the status lines.

Success: the last line is `HTTP/2 200`. The lines before it are `302`
redirects, which is normal.

Not working:
- `404`: the file moved or was renamed. Open
  https://github.com/Tensegritics/ClojureDart and read the README's "Your
  first app" section: it names the current way to get `deps.edn`.
- `Could not resolve host`: no network, or GitHub is down.
- The README says the project moved (e.g. to GitLab or Codeberg): use the
  new location, or write `deps.edn` by hand (Step 3, plan B).

## Step 3: download `deps.edn`

```sh
curl --fail --location \
  https://github.com/Tensegritics/ClojureDart/releases/latest/download/deps.latest.edn \
  --output deps.edn
cat deps.edn
```

Watch the address: `releases/latest/download/` (`latest`, then `download`
in the singular). A typo gives `curl: (56) The requested URL returned error:
404`.

Success: `cat` prints this (version and sha will be newer):

```clojure
{:paths ["src"]
 :deps {tensegritics/clojuredart
        {:git/url "https://github.com/tensegritics/ClojureDart.git"
         :tag "0.9.20261002"
         :sha "247b3c2c5f2af8378e49a8f1271fb4e45e4a6982"}}
 :aliases {:cljd {:main-opts ["-m" "cljd.build"]}}
 :cljd/opts {:kind :flutter ; choose :flutter or :dart
             :main change.me}} ; replace change.me with your main namespace
```

What each line means:

| Line | Meaning |
|---|---|
| `{` … `}` | The whole file is one EDN map: keys (`:paths`, `:deps` …) with values. |
| `:paths ["src"]` | Where your source files live: the folder `src/`. |
| `:deps {…}` | The libraries this project uses. Only one: ClojureDart itself. |
| `tensegritics/clojuredart` | The library's name (`organisation/project`). |
| `:git/url "…"` | Get it straight from its git repository (no jar on Maven). |
| `:tag "0.9.20261002"` | The release, a human-readable label. |
| `:sha "247b…"` | The exact commit. The CLI checks that tag and sha match, so this pins the version: everyone gets the same ClojureDart. |
| `:aliases {:cljd …}` | Named shortcuts. `clj -M:cljd …` means "use the `:cljd` alias". |
| `:main-opts ["-m" "cljd.build"]` | What the alias does: run (`-m`) the namespace `cljd.build`, ClojureDart's build tool. Words after `clj -M:cljd` (`init`, `flutter` …) are passed to it. |
| `:cljd/opts {…}` | Settings for ClojureDart itself. |
| `:kind :flutter` | Build a Flutter app (`:dart` would be a command-line program). |
| `:main change.me` | The namespace that holds `main`, where the app starts. A placeholder to replace. |
| `; …` | A comment, to the end of the line. |

**Plan B, if the template is gone:** write the file by hand with the
content above, taking `:tag` and `:sha` from the project's git repository:

```sh
git ls-remote --tags https://github.com/Tensegritics/ClojureDart.git | tail -5
```

Each line is `<sha>  refs/tags/<tag>`. Use the newest tag and its sha.

## Step 3b: make sure this ClojureDart understands our Dart

ClojureDart's compiler asks a small Dart helper (the "analyzer") about Dart
and Flutter classes. Each ClojureDart version knows only the Dart versions
that existed when it was made. If our Dart is newer than the ClojureDart
**release**, the compile step does not fail: it **hangs silently** after
`pub get`, with no CPU use.

Check which Dart the shell has:

```sh
dart --version
```

On 2026-12-17 the shell had **Dart 3.14.0** (Flutter 3.50.1), and the latest
ClojureDart release, `0.9.20261002`, predates the commit "support for dart
3.14". The fix is on ClojureDart's `main` branch, so we pin `main` instead of
the release. Ask git for the newest commit on `main`:

```sh
git ls-remote https://github.com/tensegritics/ClojureDart.git refs/heads/main
```

It prints `<sha>  refs/heads/main`. In `deps.edn`, **remove the `:tag`
line** (a tag must match its sha, and this sha has no tag) and put the new
sha in `:sha`:

```clojure
 :deps {tensegritics/clojuredart
        {:git/url "https://github.com/tensegritics/ClojureDart.git"
         :sha "8f9787e48f0559e61951f17e87e265072de30ce5"}}
```

The sha still pins one exact commit, so everyone gets the same code; we only
lose the friendly version label. When a release newer than 2026-12-11
exists, go back to the release template (Step 3), which is preferable.

How to recognise this problem later: `clj -M:cljd compile` (or
`clj -M:cljd flutter`) prints `Got dependencies` or
`Compiling cljd.core to Dart 3` and then nothing, for minutes, and Activity
Monitor shows `java` and `dartvm` at 0% CPU. The early warning is in the
package list it prints first: **`+ analyzer 6.4.1`** (any `6.x`) means the old
helper, which will hang on Dart 3.14. The fixed helper uses analyzer `14.x`.
ClojureDart has no verbose flag that shows this; the CPU check is the test.
Stop it with `Ctrl+C`, delete the helper cache with `rm -rf .clojuredart`,
and pin a newer ClojureDart as above.

## Step 4: name the main namespace

A **namespace** is Clojure's unit of code, like a module. Its name maps to a
file path: dots become folders, and dashes become underscores. We call ours
`baza.hello`, so its file will be `src/baza/hello.cljd`.

Replace the placeholder:

```sh
sed -i.bak -e 's/change\.me/baza.hello/' deps.edn && rm deps.edn.bak
cat deps.edn
```

- `sed -e 's/OLD/NEW/'` substitutes text. `\.` means a literal dot (a bare
  `.` would match any character).
- `-i.bak` edits the file in place and keeps a backup `deps.edn.bak`
  (written this way, it works on both macOS and Linux sed); `rm` deletes the
  backup.

Success: the last line now reads `:main baza.hello}}`. You can also make
this edit in VS Code by hand.

## Step 5: generate the Flutter project

```sh
clj -M:cljd init
```

What happens:
1. The Clojure CLI reads `deps.edn` and downloads ClojureDart from git (first
   time only, into `~/.gitlibs`).
2. `cljd.build init` runs `flutter create` for you: `android/`, `ios/`,
   `lib/`, `pubspec.yaml` (Flutter's own project file), `test/` and so on.
3. It adds the Dart packages ClojureDart needs to `pubspec.yaml`, and makes
   `lib/main.dart` start your compiled Clojure code.

Success (about 20 seconds): it ends with
`👍 All setup! Let's write some cljd in baza.hello`.

Not working:
- `WARNING: Specified aliases are undeclared … [:cljd]` followed by
  `init (No such file or directory)`: there is no `deps.edn` in this folder.
  Check with `ls` and `pwd`; go back to Step 3.
- `flutter: command not found` or `Cannot find flutter`: you are not in the
  dev shell (Step 0).
- `Error building classpath … git` or `Unable to clone`: network or git
  problem; try `git ls-remote https://github.com/tensegritics/ClojureDart.git`.

Ignore what the output says about `lib/main.dart` and `flutter run`: with
ClojureDart, you do not edit `lib/` and you start the app as in Step 8.

## Step 6: write the app

Make the folder for the namespace and the file:

```sh
mkdir -p src/baza
```

Create `src/baza/hello.cljd` in VS Code with this content:

```clojure
(ns baza.hello
  (:require ["package:flutter/material.dart" :as m]
            [cljd.flutter :as f]))

(defn main []
  (f/run
    (m/MaterialApp
      .debugShowCheckedModeBanner false
      .theme (m/ThemeData .brightness m/Brightness.dark))
    .home
    (m/Scaffold .backgroundColor m.Colors/black)
    .body
    m/Center
    (m/Text "Say Hello to Qimono"
      .textAlign m/TextAlign.center
      .style (m/TextStyle .color m.Colors/white .fontSize 20.0))))
```

Line by line:

| Code | Meaning |
|---|---|
| `(ns baza.hello …)` | Declares the namespace. Must match `:main` in `deps.edn` and the path `src/baza/hello.cljd`. |
| `(:require …)` | What this file uses. |
| `["package:flutter/material.dart" :as m]` | A **Dart** library, named by its Dart import string, under the short name `m`. Material is Flutter's standard set of widgets. |
| `[cljd.flutter :as f]` | ClojureDart's helpers for Flutter, under the short name `f`. |
| `(defn main [] …)` | The function the app starts with, like `main()` in Dart. |
| `(f/run …)` | Starts the Flutter app. It takes a chain of widgets: each one goes inside the one before. |
| `(m/MaterialApp …)` | The outermost widget: a Material app. `(m/X …)` creates a Dart object of class `X`. |
| `.debugShowCheckedModeBanner false` | A **named argument**: `.name value` is Dart's `name: value`. Hides the red "DEBUG" ribbon, which a round watch screen would clip. |
| `.theme (m/ThemeData .brightness m/Brightness.dark)` | Dark theme. `m/Brightness.dark` is the enum value `Brightness.dark`. |
| `.home` | "Put the next widget in the `home` slot of the one before." |
| `(m/Scaffold .backgroundColor m.Colors/black)` | A basic screen with a black background (black saves battery on OLED watch screens). `m.Colors/black` is the static field `Colors.black`. |
| `.body` | "Put the next widget in the `body` slot." |
| `m/Center` | Centres its child; the watch screen is round, so the centre is the safe place. |
| `(m/Text "Say Hello to Qimono" …)` | The text itself. |
| `.textAlign m/TextAlign.center` | Centre the lines if the text wraps. |
| `.style (m/TextStyle …)` | White text, 20 logical pixels. |

## Step 7: find the watch's device id

```sh
flutter devices
```

Copy the id in the second column of the watch's line, e.g.
`adb-RFAW202ZP7L-vz1qTe._adb-tls-connect._tcp`. Not listed: see Step 0.2.

## Step 8: build, install and run on the watch

```sh
clj -M:cljd flutter -d adb-RFAW202ZP7L-vz1qTe._adb-tls-connect._tcp
```

(Put your watch's id after `-d`.)

What happens:
1. ClojureDart compiles `src/**/*.cljd` to Dart (into `lib/cljd-out/`).
2. It starts `flutter run -d <id>`: Gradle builds a debug APK, `adb` installs
   it on the watch over Wi-Fi, and the app starts.
3. It keeps watching your files: save a `.cljd` file and the app reloads on
   the watch (hot reload).

**The first run is slow**: Gradle downloads its own tools and libraries once
(several minutes, sometimes more than 10). Later runs take seconds to a
minute.

Success: lines like `Installing build/app/outputs/flutter-apk/app-debug.apk…`
then `Syncing files to device SM R920…`, and **"Say Hello to Qimono"** in
white on black on the watch.

Try a change: edit the text in `baza/src/qimono/baza.cljd` and save. The
watch updates without a new install. The commands, and the VS Code profile,
are in [watch-debug-live-reload.md](watch-debug-live-reload.md). If it does
not update, press `r` in the `flutter run` terminal (hot reload) or `R`
(hot restart).

Not working (look for these words in the output):
- `No supported devices connected` or `No devices found with name or id`:
  the watch dropped off the network. Step 0.2, then copy the id again.
- `device offline`, `connection refused`, `failed to connect`: wireless
  debugging is off or the IP changed. Turn it off and on again on the watch;
  `adb devices -l`.
- `Failed to install the following Android SDK packages` or `SDK location
  not found`: Gradle wants an Android SDK part (platform, build tools, NDK
  version) that the Nix shell does not have. The SDK is read-only, so add
  the version it names to `android/flake.nix` and enter `nix develop` again.
  The same problem can look like `Installing NDK (Side by side) 28.2` then
  `sdkmanager'' finished with non-zero exit value 1`: Gradle tried to
  download the NDK into the read-only SDK. Seen on 2026-12-17: Flutter 3.50.1
  wants NDK `28.2.13676358`, so the flake now has that one.
- `No space left on device`: the first build writes several GB (Gradle
  cache, NDK). Check `df -h /` before starting.
- `INSTALL_FAILED_INSUFFICIENT_STORAGE`: free space on the watch.
- `INSTALL_FAILED_UPDATE_INCOMPATIBLE`: an old build with another signature
  is installed; uninstall it on the watch, or `adb uninstall <package>`.
- Nothing happens after `Got dependencies` for minutes: ClojureDart is too
  old for our Dart. See Step 3b.
- Compile errors from ClojureDart (`Unable to resolve symbol`,
  `No such namespace`): a typo in `hello.cljd`, or the `ns` name does not
  match `:main` and the file path (Step 4, Step 6).
- `Could not resolve all dependencies`, `Read timed out`: Gradle's download
  failed; check the network and run again.

To stop: press `q` in the terminal, or `Ctrl+C`.

## Step 9: save the work

The project's `.gitignore` (made by `flutter create`) already keeps
`build/` and `.dart_tool/` out of git; the repo's own `.gitignore` keeps out
APKs, jars and `.cljd` caches. Commit the source, not the build output:

```sh
git status        # check: no build/ or *.apk in the list
git add .
git commit -m "baza: Say Hello to Qimono on the watch"
git push
```

## Lessons from the first run (2026-12-17)

What went wrong the first time, so nobody loses the time again:

- **ClojureDart release too old for Dart 3.14**: silent hang. The tell is
  `+ analyzer 6.x` in the package list (Step 3b).
- **Disk full**: the NDK unpack and Gradle failed with unrelated-looking
  messages. Check `df -h /` first (Step 0).
- **NDK version**: Flutter 3.50.1 wants NDK `28.2.13676358`; the read-only
  Nix SDK must have exactly that (`android/flake.nix`).
- **`sed -i ''` inside the dev shell**: the shell's `sed` is GNU sed, which
  reads `''` as a file name and prints `can't read : No such file or
  directory` (the edit still happens). Use `sed -i.bak … && rm file.bak`,
  which works with both GNU and macOS sed.
- **Old shell still open in another terminal**: `nix-collect-garbage`
  keeps whatever a running program uses, so the old SDK (3.2 GB) stayed.
  `exit` every old dev shell before collecting garbage.
- **`init` with another namespace**: if `:main` in `deps.edn` is, say,
  `qimono.baza`, the file must be `src/qimono/baza.cljd` with
  `(ns qimono.baza …)`; `init` writes `lib/main.dart` for that name.
- **Relaunch from the watch**: the first launch (by `flutter run`) worked;
  after closing the app, opening it again from the watch's app list did not
  start it. Not yet explained; see ZUMI-011 findings.

A proposal to automate these checks: `docs/proposals/babashka-build-wrapper.md`.
