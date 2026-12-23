# ZUMI-010: Name, mascot and artwork

Status: done 2026-12-23 (name and mascot 2026-12-15; ZUMI poster v2 accepted by Albert, FIDI keeps version 1 for now)
Milestone: M4

## Name

**ZUMI**, Esperanto *zumi*, "to buzz". Chosen by Albert in the naming game
(`the-naming-game-002.pdf`) over SONORU (scored 18/20), VEKIGXU and ATENTU,
because the buzz opens the haptic UX milestone (ZUMI-006). Infinitive in
`-i`, like FIDI. Emergency mode: **ZUMADO** (continuous buzzing).

## Mascot

The hummingbird. See `specs/zumi/README.md` for the reasons. The bird remains
a bird.

## Artwork rules

- Image generators draw store logos badly and Apple forbids altered or
  invented badges, so prompts ask for **empty badge plates**; official badges
  are composited afterwards, only where we are entitled to them (ZUMI-009).
- Long text is set in layout (Canva or the design canvas), not in the
  generator: prompts keep on-image text short.
- Always "Qimono (TM)", never other people's names.

## Prompt 1: ZUMI poster (for Grok)

> Create a vibrant, polished promotional poster for **ZUMI**, a smartwatch and
> phone app by Qimono (TM). Use the established Qimono (TM) palette and brand
> style from earlier Qimono artwork: deep navy, electric cyan accents, clean
> modern typography, high-end 3D illustration quality with soft cinematic
> lighting. Landscape, 4:3.
>
> **Hero:** a real hummingbird (a South American species: iridescent emerald
> green back, glittering throat, slim straight bill), drawn naturalistically
> with warm personality but no cartoon props, hovering in the centre. Its
> wings are a motion blur, and inside the blur the wingbeats become glowing
> cyan haptic waveform lines, like a vibration signal on an oscilloscope.
> The waveform flows from the bird's wings to two wrists below it.
>
> **Two wrists, one bird:** bottom left, a wrist wearing a round smartwatch
> (Galaxy-Watch-style round face); bottom right, a wrist wearing a
> rounded-rectangle smartwatch. Generic devices, no real brand logos. Both
> screens show the same simple dark alert card with a small hummingbird icon
> and one short line: "qimono.online · post-quantum OK". Tiny vibration arcs
> around both watches.
>
> **Background:** a modern tech headquarters at blue hour, softly out of
> focus: server rack lights, a large window with a city skyline, a subtle
> lattice pattern hinting at quantum cryptography. Calm, confident, not
> busy.
>
> **Text on the image (exactly, nothing else):**
> - Title, top centre, bold geometric 3D lettering in cyan and white with a
>   thin glowing outline: **ZUMI**
> - Tagline under the title: **Alerts you can feel.**
> - A round seal, top right: **POST-QUANTUM ONLY** with a small padlock.
> - Bottom right: two **empty** dark rounded-rectangle badge plates with a
>   thin cyan border, stacked, with no text and no logos inside (official
>   store badges are added later).
> - Bottom left: the Qimono (TM) "Qi" circle logo and **By Qimono™**, small.
>
> Do not draw any app store, Google, Apple, Amazon or F-Droid logos. Do not
> add extra words, fake UI text or watermarks.

**After generation:** add the badge plate contents in layout. Until ZUMI is
listed: "Coming soon to F-Droid" and "iOS and watchOS beta on TestFlight" as
plain text (Apple has no TestFlight badge). After listing: the official F-Droid
badge `https://f-droid.org/badge/get-it-on.svg`.

## Prompt 2: the FIDI suite *panfleto* (for Grok)

> Create a wide promotional illustration for **FIDI**, a quantum-ready
> software suite by Qimono (TM). Use the established Qimono (TM) palette and
> style from earlier Qimono artwork: deep navy, electric cyan, warm golden
> accents, premium 3D illustration, cinematic golden-hour light. Landscape,
> 16:9.
>
> **Scene:** an African savanna at golden hour: tall dry grass, two flat-top
> acacia trees, a warm sky with a faint lattice pattern in the clouds hinting
> at quantum cryptography.
>
> **The guardian:** on a large flat rock, left of centre, a **secretary bird**
> (FIDI's mascot), drawn naturalistically: long legs, upright posture,
> eagle-like head, black crest feathers, orange face. One foot firmly planted
> on the rock. It stands calm and watchful, looking up and to the right.
>
> **The messenger:** at the secretary bird's eye level, a **hummingbird**
> (ZUMI's mascot, iridescent emerald green, glittering throat) hovers, wings
> a blur with faint cyan waveform lines in the blur. The two birds look at
> each other: guardian and messenger, two continents meeting.
>
> **Space for content:** keep the right third of the image calmer (open sky
> and grass) for three content cards added later in layout.
>
> **Text on the image (exactly, nothing else):**
> - Top left, bold geometric lettering: **FIDI**
> - Under it: **The quantum-ready suite**
> - Bottom left, small: the Qimono (TM) "Qi" circle logo and **By Qimono™**
>
> No store logos, no extra words, no watermarks. The birds remain real birds:
> no clothes, gadgets or props.

**Cards to set in layout (right third):**

- **FIDI**, *fidi* = to trust. Post-quantum signature checks (ML-DSA) for the
  Guix package suite, an MCP server you can ask, and a weekly report of how
  quantum-ready the internet is.
- **ZUMI**, *zumi* = to buzz. Post-quantum alerts on your wrist: Wear OS
  and Apple Watch, a haptic language you can feel, ZUMADO emergency mode.
- **ARANGXU**, *aranĝu* = arrange! Lowest-energy arrangements: H2 ground
  state with exact diagonalization and VQE, fleet routing next.
- Footer: "AGPL-3.0 · github.com/qimono-repos/fidi · Coming soon to F-Droid
  · iOS and watchOS beta on TestFlight".

## Acceptance criteria

- [x] AC1 Both images generated and stored next to their product (`zumi/assets/`, `assets/`) with the
      prompt that made them.
- [ ] AC2 No unentitled logo in any published version (ZUMI-009, AC3).
