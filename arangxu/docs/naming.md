# Naming: ARANGXU

Worksheet from *The Naming Game 001* (Qimono (TM) naming dossier).
Rule: meaning first, Esperanto second, mutation third, coolness last.
Completed 2026-12-03 (Paramaribo, UTC-3).

## A. Product truth

Turn a molecule or a robot fleet into an energy function and find its
lowest-energy arrangement, classically and with quantum algorithms, side by side.

## B. Core metaphor

**Arrangement.** Physics talks about "the lowest-energy arrangement" of a
system. For H2 it is how two electrons occupy four spin-orbitals; for a drone
fleet it is which drone visits which site, in which order. The solver's job is
to arrange things until nothing can settle lower.

## C. Semantic field

arrange, order, organize, settle, rest, valley, bottom, ground state, minimum,
landscape, route, path, travel, guide, swarm, fleet, molecule, bond, find, search.

## D. Esperanto search

| Root / form | Meaning | Note |
|---|---|---|
| aranĝi, aranĝu, aranĝo | to arrange, "arrange!", arrangement | covers both domains |
| vojaĝi, vojaĝu | to travel, "travel!" | strong for drones, silent on chemistry |
| trovi, trovu | to find, "find!" | true but generic |
| ripozi, ripozu | to rest, "rest!" | ground state as rest; reads as lazy |
| serĉi, serĉu | to search, "search!" | evokes Grover search, which ARANGXU does not do |
| valo | valley | too close to English "value" |

## E. Morphology

The volitive / imperative `-u` gives a verb-shaped identity, like FORGXU
("forge!") and RAKONTU ("tell!"): the product is an action. *Aranĝu* =
"arrange!", what the user asks the solver to do.

## F. X-system

ĝ becomes `gx`: *aranĝu* becomes **arangxu**. The X is a real
transliteration, not decoration, and it shares the `gx` of FORGXU and PARIGXU.

## G. Mutation pass

- Exact X-system form: **ARANGXU** (kept).
- Noun form ARANGXO ("arrangement"): names the result, not the action; kept as
  a possible name for the report format.
- Shortened ARANGX: loses the vowel ending and the grammar; rejected.

## H. Speech test

"I'm working on ARANGXU today." "We shipped ARANGXU 0.1." "ARANGXU has a bug
in the stage-two penalty." Esperanto stress falls on the second-to-last
syllable: a-RAN-joo.

## I. Visual test

`ARANGXU` / `arangxu` / `python-arangxu`: seven letters, starts and ends with
open vowels, the `GX` sits in the middle like a hinge. Works as a package name
on Debian, Arch and Guix (lowercase ASCII).

## J. Ecosystem test

Beside TORCXO, THE-SPHERO, FORGXU, ELSTARU, PROXORA: a sibling (imperative,
X-system) and not a clone (different root, different rhythm).

## Scorecard

| Criterion | Score (0 to 2) |
|---|---|
| Semantic ancestor | 2 |
| Esperanto integrity | 2 |
| Mutation quality | 1 (exact form, little mutation) |
| Pronounceability | 1 (`gx` needs one explanation, as in FORGXU) |
| Visual strength | 2 |
| Implementation independence | 2 |
| UX resonance | 2 (every result is printed as an arrangement) |
| Family resemblance | 2 |
| Easter-egg factor | 2 ("lowest-energy arrangement") |
| No cringe tax | 2 |
| **Total** | **18 / 20, strong candidate** |

Runner-up: VOJAGXU ("travel!"), about 14: great for the drones, but it
forgets the molecules.

## UX consequence

Every result is presented as an arrangement: an occupation bitstring for
molecules (`0011` becomes "both electrons in the bonding orbital") and an
ordered route per robot for fleets (`HQ > A > F > HQ`).
