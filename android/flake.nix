{
  # ZUMI development shell for Android and Wear OS: ClojureDart on Flutter.
  #
  # Binary layer, labelled as such (android/README.md): Flutter, Dart and the
  # Android SDK are not in Guix, so on the Mac mini the whole toolchain comes
  # from this pinned shell. Nothing here becomes a Guix package.
  #
  # No emulator and no system images on purpose: ZUMI-011 tests on the
  # physical watches only.
  #
  # Use: `cd android && nix develop` (or `direnv allow` once, see .envrc).
  description = "ZUMI: Android and Wear OS development shell (ClojureDart on Flutter)";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  outputs = { self, nixpkgs }:
    let
      systems = [ "aarch64-darwin" "x86_64-linux" "aarch64-linux" ];

      forAllSystems = f: nixpkgs.lib.genAttrs systems (system:
        f (import nixpkgs {
          inherit system;
          config = {
            # The Android SDK is unfree; its licence must be accepted for
            # androidenv to build. Accepted for this shell only.
            allowUnfree = true;
            android_sdk.accept_license = true;
          };
        }));
    in
    {
      devShells = forAllSystems (pkgs:
        let
          # The Android Gradle plugin used by Flutter needs JDK 17, and
          # ClojureDart runs on the same JDK so there is one Java in the shell.
          jdk = pkgs.jdk17;

          # The SDK in the Nix store is read only: Gradle cannot download a
          # missing platform, build tools or NDK. These versions must match
          # what Flutter's Gradle plugin and our plugins ask for; when a build
          # says "failed to install the following SDK components", add the
          # version here instead of making the SDK writable.
          android = pkgs.androidenv.composeAndroidPackages {
            platformVersions = [ "35" "36" ];
            # 36.0.0: default of the Android Gradle plugin 9.x that
            # `flutter create` (3.50) puts in new apps.
            buildToolsVersions = [ "35.0.0" "36.0.0" ];
            includeNDK = true;
            # Must equal `ndkVersion` in Flutter's FlutterExtension.kt
            # (flutter.ndkVersion, 28.2.13676358 in Flutter 3.50.1). After a
            # Flutter upgrade, check it again: grep ndkVersion in
            # packages/flutter_tools/gradle/src/main/kotlin/FlutterExtension.kt
            ndkVersions = [ "28.2.13676358" ];
            cmakeVersions = [ ];
            includeEmulator = false;
            includeSystemImages = false;
            includeSources = false;
          };
          androidSdk = android.androidsdk;
          sdkRoot = "${androidSdk}/libexec/android-sdk";
        in
        {
          default = pkgs.mkShell {
            packages = [
              pkgs.flutter
              jdk
              (pkgs.clojure.override { inherit jdk; })
              # Runs skills/watch-connect/scripts/watch.clj, which diagnoses
              # the watch connection from inside this shell.
              pkgs.babashka
              androidSdk
            ];

            ANDROID_HOME = sdkRoot;
            ANDROID_SDK_ROOT = sdkRoot;
            ANDROID_NDK_HOME = "${sdkRoot}/ndk-bundle";
            JAVA_HOME = jdk.home;

            # adb 37's native macOS USB backend hangs at server start on the
            # Mac mini (macOS 26): the daemon never listens on tcp:5037 and
            # `flutter devices` / `flutter doctor` time out. libusb works.
            ADB_LIBUSB = "1";

            shellHook = ''
              # Flutter keeps its own config in ~/.config/flutter; point it at
              # the pinned SDK and JDK so `flutter doctor` and builds agree
              # with this shell, not with whatever else is on the machine.
              flutter config --android-sdk "$ANDROID_HOME" --jdk-dir "$JAVA_HOME" >/dev/null
              export PATH="$ANDROID_HOME/platform-tools:$PATH"
              echo "ZUMI shell: $(flutter --version | head -1), JDK 17, $(clojure --version)" >&2
            '';
          };
        });
    };
}
