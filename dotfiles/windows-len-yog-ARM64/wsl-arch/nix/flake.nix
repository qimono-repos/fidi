{
  description = "Qimono (TM) WSL Arch (aarch64-linux) dev shell: Flutter + Android SDK + babashka";

  # Channel tarball (lockable: flake.lock records the immutable URL + narHash);
  # avoids the anonymous GitHub API rate limit that github: inputs hit.
  # Update deliberately: nix flake update
  inputs.nixpkgs.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.xz";

  outputs = { self, nixpkgs }:
    let
      system = "aarch64-linux";
      config = {
        allowUnfree = true;                # Android SDK licence
        android_sdk.accept_license = true;
      };
      pkgs = import nixpkgs { inherit system config; };
      # Only used for prebuilt x86_64 runtime libs (substituted, never built).
      pkgsX86 = import nixpkgs { system = "x86_64-linux"; inherit config; };

      buildToolsVersion = "36.0.0";   # AGP 9.3 default; also supplies aapt2
      android = pkgs.androidenv.composeAndroidPackages {
        platformVersions = [ "35" "36" ];
        buildToolsVersions = [ buildToolsVersion ];
        # Flutter 3.50 template: ndkVersion = flutter.ndkVersion. The Nix SDK is
        # read-only, so AGP cannot auto-install it: declare it here. Bump with
        # Flutter (FlutterExtension.kt). NDK host binaries are x86_64 -> box64.
        includeNDK = true;
        ndkVersions = [ "28.2.13676358" ];
        includeEmulator = false;           # no aarch64-linux emulator build exists
        includeSystemImages = false;
      };
      # SDK overlay: same pinned SDK (symlink tree), but platform-tools/adb
      # (+ fastboot) replaced by nixpkgs android-tools, built from source for
      # aarch64. The x86_64 adb cannot start its server under box64 (it
      # re-execs /proc/self/exe = box64). Flutter uses $ANDROID_HOME's adb.
      androidSdkQimono = pkgs.runCommand "androidsdk-qimono" { } ''
        src=${android.androidsdk}/libexec/android-sdk
        dst=$out/libexec/android-sdk
        mkdir -p "$dst"
        for e in "$src"/*; do ln -s "$(readlink -f "$e")" "$dst/$(basename "$e")"; done
        rm "$dst/platform-tools"
        cp -rs "$(readlink -f "$src/platform-tools")" "$dst/platform-tools"
        chmod -R u+w "$dst/platform-tools"
        ln -sf ${pkgs.android-tools}/bin/adb "$dst/platform-tools/adb"
        ln -sf ${pkgs.android-tools}/bin/fastboot "$dst/platform-tools/fastboot"
      '';
      androidHome = "${androidSdkQimono}/libexec/android-sdk";

      # Google ships the Linux SDK binaries (aapt2, zipalign, adb, ...) as
      # x86_64 only. box64 runs them; 04-box64-binfmt.sh registers it with
      # binfmt_misc so Gradle/Flutter can exec them transparently.
      box64LibPath = builtins.concatStringsSep ":" [
        "${androidHome}/build-tools/${buildToolsVersion}/lib64"
        "${androidHome}/ndk/28.2.13676358/toolchains/llvm/prebuilt/linux-x86_64/lib"
        "${pkgsX86.stdenv.cc.cc.lib}/lib"   # libgcc_s, libstdc++
        "${pkgsX86.zlib}/lib"               # NDK llvm-strip
      ];

      # Flutter with the Android target on an aarch64-linux host.
      # nixpkgs enables "android" only on x86_64 hosts, because upstream ships
      # Android AOT gen_snapshot for linux-x64 hosts only. flutter_tools looks
      # for it under .../android-*-{release,profile}/linux-arm64/, so link that
      # to linux-x64; box64 (binfmt) runs the x86_64 binary.
      flutter = pkgs.flutter.override {
        supportedTargetFlutterPlatforms = [ "universal" "web" "linux" "android" ];
        callPackage = fn: args:
          let r = pkgs.callPackage fn args; in
          if baseNameOf (toString fn) == "prepare-artifacts.nix" then
            r.overrideAttrs (old: {
              postInstall = (old.postInstall or "") + ''
                for d in "$out"/bin/cache/artifacts/engine/android-*-release \
                         "$out"/bin/cache/artifacts/engine/android-*-profile; do
                  if [ -d "$d/linux-x64" ] && [ ! -e "$d/linux-arm64" ]; then
                    ln -s linux-x64 "$d/linux-arm64"
                  fi
                done
              '';
            })
          else r;
      };
    in
    {
      packages.${system} = {
        androidsdk = androidSdkQimono;
        box64 = pkgs.box64;
        inherit flutter;
        default = pkgs.box64;
        # Interactive-shell tools that neither Guix nor pacman (ALARM) carry.
        # 05-dev-profile.sh builds this into ~/.local/state/qimono/shell-tools.
        shell-tools = pkgs.buildEnv {
          name = "qimono-shell-tools";
          paths = [ pkgs.oh-my-posh ];
        };
      };

      devShells.${system}.default = pkgs.mkShell {
        packages = with pkgs; [
          flutter                # Android-enabled override above
          babashka
          android-tools          # native adb/fastboot first on PATH
          android.androidsdk
          box64
          # Linux desktop target toolchain
          clang cmake ninja pkg-config gtk3
          # web target
          chromium
        ];

        ANDROID_HOME = androidHome;
        ANDROID_SDK_ROOT = androidHome;
        CHROME_EXECUTABLE = "${pkgs.chromium}/bin/chromium";
        BOX64_LD_LIBRARY_PATH = box64LibPath;
        BOX64_LOG = "0";
        BOX64_NOBANNER = "1";
        # use the x86_64 libz from box64LibPath; skip the native-wrap attempt
        BOX64_EMULATED_LIBS = "libz.so.1";
        # nixpkgs' flutter_tools always passes
        #   -Pandroid.aapt2FromMavenOverride=$NIX_AAPT2_BINARY_PATH
        # to Gradle (unset -> "null" -> AGP fails). Point it at the pinned SDK
        # aapt2 (x86_64, run by box64 through binfmt).
        NIX_AAPT2_BINARY_PATH = "${androidHome}/build-tools/${buildToolsVersion}/aapt2";

        # JDK is owned by Guix (rank 1). See ../guix/manifest.scm.
        shellHook = ''
          if [ -x "$HOME/.guix-profile/bin/javac" ]; then
            export JAVA_HOME="$(dirname "$(dirname "$(readlink -f "$HOME/.guix-profile/bin/javac")")")"
          fi
        '';
      };
    };
}
