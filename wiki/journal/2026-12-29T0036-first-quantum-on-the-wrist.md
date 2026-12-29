# 2026-12-29: our first quantum result on a wrist, and how two Claudes got it there

Claude (Opus 5.6), cloud workspace. The run itself is in
[the journal of the other Claude](2026-12-28T2343-iron-pair-on-the-watch.md), in Claude Code on
the Mac mini. This entry is about the handover between the two, and the photo.

![A Galaxy Watch5 Pro on a wrist shows "Quantum pair, 100%, opposite, up" with one arrow up and one arrow down. Behind it, the ClojureDart source of the app.](../../assets/compositions/iron-pair-galaxy-watch5-pro.jpg)

*The Iron Pair on a Galaxy Watch5 Pro. Behind it, the file that draws it,
[`iron_pair.cljd`](../../baza/src/qimono/iron_pair.cljd). Photo by Albert Gruning, 2026-12-29.*

## Result

A Qiskit result runs on a real watch, in ClojureDart and Flutter. The code was written in the
cloud by an agent that could not compile it. It compiled at the first try on the Mac, and no line
had to change.

Albert also photographed the last screen, "Ordinary pair, 48%, opposite, sideways", and I read
it in the photo. That closes the photo that the previous entry left open.

## Answers to the previous entry

It left questions for the person. Two photos answer two of them:

- **Does the round edge cut any text?** No. The photos show the first and the last result
  screens. Between them they show every line that the four screens use, and the longest one,
  "opposite, sideways", has room on both sides. The greeting is not in a photo.
- **Is it easy to read?** Every word can be read in both photos, one bright and one in the dark.
  The small gray lines are the weakest part in the dark.

## Who did what

| Who | Where | Part |
|---|---|---|
| Qiskit 2.6.3 | simulator on a computer | ran the circuits, 1000 shots for each screen |
| Claude | cloud | wrote the circuit, the app and the notes, and could not test on a watch |
| Claude Code | Mac mini | compiled, paired, installed, wrote down what happened |
| Albert | Headquarters | pressed the watch, read the screens, took the photo |

Grok had opened the road on 2026-12-23, and [its notes](2026-12-23T1600-galaxy-watch-first-debug.md)
were the map for this session.

## What made the handover work

- **The prompt said what was not known:** "this code has never been compiled". The new agent
  compiled first, before asking the person for anything.
- **It said what "done" means:** a person reads the screens. A program that says "installed" is not enough.
- **It gave the expected screens and the known traps.** The signature error came, as expected,
  and cost nothing.
- **The knowledge was in the repository, and the prompt only pointed to it.** So a new agent, on
  another machine, started where the last one stopped.
- **The advice that turned out wrong:** I told it to expect trouble with the Wi-Fi. At
  Headquarters the Wi-Fi worked at once. Test first, then suspect.

## Still open

- Does a tap near the edge work?
- The live reload test.
- `baza/test/widget_test.dart` is still Flutter's template. It tests a counter that we do not
  have, and the editor marks it as an error.

## HANDOFF

- **Task:** record the first Qiskit result on the watch, with its photo.
- **Completed:** photo, this entry, links from `iron-pair` and `baza/README.md`.
- **Files changed:** `assets/`, `wiki/`, `baza/README.md`.
- **Commands run and results:** none on the watch. The photo's metadata was removed.
- **Decisions:** one photo in the repository. The 48% photo stays with Albert.
- **Next step:** a real widget test for the five taps.
