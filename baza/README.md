# baza

*Baza* is Esperanto for "basic". It is the smallest ClojureDart app that proves our
watch path: it starts on a real Wear OS watch and shows **Say Hello to Qimono**.
ZUMI is built on what we learn here.

- **Code:** the greeting is in [`src/qimono/baza.cljd`](src/qimono/baza.cljd).
- **Tap the greeting:** the [Iron Pair](../lab/iron-pair/README.md), a small Qiskit result on the wrist.
- **From zero to the watch:** [bootstrap](../wiki/bootstrap-clojuredart.md).
- **Change a text and see it on the watch:** [live reload](../wiki/watch-debug-live-reload.md).
- **The watch does not connect:** [watch-connect skill](../skills/watch-connect/SKILL.md).
- **The compile hangs:** [ClojureDart and Dart 3.14](../wiki/fixes/clojuredart-dart-3.14-hangs.md).

Seen running on a Galaxy Watch5 Pro. No emulators: a change counts when somebody
reads it on a watch.
