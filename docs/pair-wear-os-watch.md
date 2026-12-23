# Pair a Wear OS watch with the Mac for development

The same menus, run from Arch on WSL2 (ARM) until the watch showed a
reloaded line, are in [watch-debug-live-reload.md](watch-debug-live-reload.md).

How a Galaxy Watch was paired with the Mac mini for ZUMI (ZUMI-011 runs on
physical watches only, no emulators). Done on a Galaxy Watch5 Pro (SM-R920),
One UI Watch on Android 16. The menus differ from older Wear OS guides, which
point to "System → About → Build number".

Most Wear OS watches have no USB data connection, so adb reaches them over
Wi-Fi. The watch and the Mac must be on the same Wi-Fi network.

## 1. Turn on developer mode (on the watch)

1. On the watch face, swipe down from the top of the screen to open the
   **Quick panel**.
2. Tap the **gear icon** to open **Settings**.
3. Scroll down and tap **About watch** (the "i" icon).
4. Tap **Software information**.
5. Tap **Software version** about 6 times, until the watch shows
   **"Developer mode turned on"**.

**Developer options** now appears at the bottom of **Settings**.

## 2. Turn on wireless debugging (on the watch)

1. In **Settings**, open **Developer options**.
2. Turn on **ADB debugging** and accept the prompt.
3. Turn on **Wireless debugging** (it may be called **Debug over Wi-Fi**) and
   accept the prompt. The screen shows the watch's IP address and a
   **connect port**.
4. Tap **Pair new device**. The watch shows a **pairing code** and a
   **pairing port**. Keep this screen open for the next step.

The pairing port and the connect port are different numbers.

## 3. Pair from the Mac

Inside the ZUMI dev shell (see [direnv-for-cd.md](direnv-for-cd.md)):

```sh
cd ~/source/repos/qimono-repos/fidi/android
nix develop

adb pair <watch-ip>:<pairing-port>   # type the pairing code when asked
```

Expected: `Successfully paired to <ip>:<port> [guid=adb-…]`.

Pairing happens once: the watch remembers the Mac.

## 4. Connect and check

After pairing, adb usually finds the watch on the network by itself (mDNS)
and connects. Check:

```sh
adb devices -l
flutter devices
```

The watch shows up as `adb-<serial>-<id>._adb-tls-connect._tcp`, and
`flutter devices` lists it under "wirelessly connected device", e.g.
`SM R920 (wireless) • … • Android 16 (API 36)`.

If it does not show up, connect by hand with the **connect port** from the
main Wireless debugging screen (not the pairing port):

```sh
adb connect <watch-ip>:<connect-port>
```

## Troubleshooting

- **`Device <ip>:<port> is offline`** in `flutter devices`: a stale entry,
  often from `adb connect` to the pairing port. Remove it with
  `adb disconnect <ip>:<port>`.
- **Watch missing after a restart or Wi-Fi change:** turn Wireless debugging
  off and on again on the watch, then run `adb devices`. The IP and connect
  port can change; pairing does not need repeating.
- **adb hangs on start on macOS:** the dev shell sets `ADB_LIBUSB=1` for this;
  use adb from inside `nix develop`.
- Wireless debugging turns itself off to save battery and when the watch
  leaves the network. Turn it on again before each session.
