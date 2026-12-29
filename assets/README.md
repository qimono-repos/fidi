# assets/: FIDI's images, the way designers keep them

Images belong to their product: FIDI's here, ZUMI's in
[`zumi/assets/`](../zumi/assets/README.md). `wiki/` is prose that links to them.

## Two folders

- **`components/`**: one file per element of a picture (a bird, a background,
  a waveform, a wordmark, the logotype), so each can be reused, replaced or
  restyled without redrawing the rest. Birds and scenes are transparent PNGs;
  shapes, wordmarks and logos are SVG.
- **`compositions/`**: the finished pictures, each with a `<name>.layers.md`
  that lists its components bottom to top, and the prompt that made it.

## File states

| You see | It means |
|---|---|
| `name.svg` / `name.png` / `name.jpg` | done |
| `name.prompt.txt` with no image beside it | pending: the prompt for an image generator, ready to run |
| `name.pending.md` | pending, but not for a generator (set by hand, or an official file to copy) |

When a pending image arrives, save it with the same name and keep its prompt
next to it as the record of how it was made.

## FIDI's files

| File | State |
|---|---|
| `compositions/fidi-panfleto.jpg` | done (version 1, Grok), in use |
| `compositions/fidi-panfleto-v2.prompt.txt` | pending: the same scene in the STILo palette |
| `components/lattice-overlay.svg` | done (drawn in code), shared with ZUMI |
| `components/savanna-background.prompt.txt` | pending |
| `components/secretary-bird.prompt.txt` | pending |
| `components/fidi-wordmark.pending.md` | pending, set by hand |
| `components/nist-logo.pending.md` | pending: NIST's permission. Until then we write the name |
| `compositions/hybrid-key-agreement.svg` | done (drawn in code), used by `wiki/post-quantum-map.md` |
| `compositions/iron-pair-galaxy-watch5-pro.jpg` | done (photo by Albert Gruning, 2026-12-29), used by `wiki/iron-pair.md` |
| `components/qimono-logotype.pending.md` | pending: official file from `qimono-repos/stilo`, never generated; shared with ZUMI |

Palette: `qimono-repos/stilo`, `skills/qimono-palette`.
