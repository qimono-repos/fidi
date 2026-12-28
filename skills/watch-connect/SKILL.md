---
name: watch-connect
description: Connect a physical Wear OS or Galaxy Watch to adb and Flutter over Wi-Fi, and find out why it does not connect. Use when the watch is not listed by adb or flutter devices, pairing fails or times out, the watch is offline or unauthorized, or a person has to press things on the watch for you.
---

# Connect a watch, with a person as your hands

You can run commands. You cannot see or touch the watch. A person can, and may be
in a coffee shop, tired, reading a small round screen. You own the diagnosis.
They own one tap at a time.

## The loop

1. Run `bb scripts/watch.clj`, with the values you have.
2. It prints `STATE`, `WHY`, maybe `RUN`, maybe `SAY`.
3. Do `RUN` yourself.
4. Give the person `SAY`, in their language. Then stop and wait.
5. Put what they read to you in the next run. Repeat until `STATE: connected`.

```sh
bb scripts/watch.clj                                  # what does adb see?
bb scripts/watch.clj --ip IP --port PORT              # the Wireless debugging screen
bb scripts/watch.clj --ip IP --pair-port PORT --code CODE   # the Pair new device screen
```

No Babashka? Follow the table below by hand.

| STATE | Meaning | Who acts |
|---|---|---|
| `misread` | the number cannot exist | person reads it again |
| `no-adb` | not in the dev shell | you |
| `need-address` | nothing to test yet | person reads one screen |
| `network` | the watch cannot be reached | person changes network. **No menu will fix it** |
| `stale-port` | closed port, most likely an old number | person reads it again; you add `--reread yes`, because a second refusal means the network |
| `offline` | adb keeps an old address | you, then person |
| `unauthorized` | the watch is asking a question | person taps |
| `ready-to-connect`, `ready-to-pair` | the way is open | you |
| `connected` | done | you: `flutter run` |

## Order matters

- **Test the network before you ask for a pairing code.** The code dies when its
  screen closes. In the real case below, three codes were wasted on a network
  that could never work.
- Have your command ready **before** you ask the person to open `Pair new device`.
- **Two screens, two ports.** `Wireless debugging` shows the connect port. `Pair new
  device` shows the pairing port and the code. Always say which screen you mean.
- After pairing, connect with the connect port. Pairing alone is not a connection.
- If `adb connect` fails on an open port, this computer is probably not paired: pair.

## How to speak to the person

- **One action per message.** Then wait for the answer.
- Say **where** they are, **what** to tap, and **what they should see** after it.
- Ask for what they **see**, not for a conclusion. "Read me the digits after the
  colon", never "is the port right?".
- Have digits read one by one, and repeat them back.
- **Say when it is not their fault.** A network problem feels like a clumsy finger.
- Do not paste a tutorial, and do not send a link in place of a step.

**Menus change.** Never insist on a name that they cannot find. Say: "Read me the
words you see on the screen". Then choose from their words. Names seen so far:

| Watch | Turn on developer options |
|---|---|
| Galaxy Watch5 Pro, Android 16 (ours) | Settings, About watch, Software information, tap Software version about 6 times |
| Galaxy Watch, [Samsung's guide](https://developer.samsung.com/health/sensor/guide/connect-watch.html) | Settings, About watch, Software, tap Software version 5 times |
| Other Wear OS | often Build number, tapped 7 times |

The goal never changes: Developer options appears in Settings. When you meet a new
name, add a row.

## After it connects

- `INSTALL_FAILED_UPDATE_INCOMPATIBLE`: another computer installed the app with its
  own debug key. `flutter run` can replace it. By hand: `adb uninstall PACKAGE`.
  That deletes the app's data on the watch, so ask first.
- The app runs but the person sees something else: ask them to wake the watch.
- **Done means that the person read the app's text to you**, not that adb said so.

## Where these rules come from

[A real session, 2026-12-23](../../wiki/journal/2026-12-23T1600-galaxy-watch-first-debug.md):
same Wi-Fi name, strong signal, and the laptop could not reach the watch. Three
codes were spent for nothing and one port was read as 430041. A phone hotspot
fixed it. Why that Wi-Fi blocked them was never proved.

On WSL2 without mirrored networking, adb cannot find the watch by itself: use the
address on its screen.

## Official documentation

- [Debug Wear OS over Wi-Fi](https://developer.android.com/training/wearables/get-started/debug-wifi):
  the normal path. It asks for the same Wi-Fi network; this skill is for when that is not enough.

Tested: every `STATE`, with a simulated adb (`tests/test-watch-skill.clj`). Not tested
yet: the whole conversation, with a real watch and a person.
