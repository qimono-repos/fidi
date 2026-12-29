# baza

*Baza* is Esperanto for "basic". It is the smallest ClojureDart app that proves our
watch path: it starts on a real Wear OS watch and shows **Tap to read the Iron Pair**.
ZUMI is built on what we learn here.

- **Code:** the first text is in [`src/qimono/baza.cljd`](src/qimono/baza.cljd).
- **Tap it:** the [Iron Pair](../wiki/iron-pair.md), a small Qiskit result on the wrist.
- **From zero to the watch:** [bootstrap](../wiki/bootstrap-clojuredart.md).
- **Change a text and see it on the watch:** [live reload](../wiki/watch-debug-live-reload.md).
- **The watch does not connect:** [watch-connect skill](../skills/watch-connect/SKILL.md).
- **The compile hangs:** [ClojureDart and Dart 3.14](../wiki/fixes/clojuredart-dart-3.14-hangs.md).

![The Iron Pair on a Galaxy Watch5 Pro: Quantum pair, 100%, opposite, up.](../assets/compositions/iron-pair-galaxy-watch5-pro.jpg)

Seen running on a Galaxy Watch5 Pro: its first text, "Say Hello to Qimono", on 2026-12-23, and
the Iron Pair on 2026-12-29. No emulators: a change counts when somebody
reads it on a watch.
