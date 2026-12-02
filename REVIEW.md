# Night session — 2026-12-01 (playtest round 1)

Thanks for playing! Your notes are now milestone **M8 Playtest round 1** in the design doc's
Roadmap, one line each. Tonight I did the quick, clear-cut ones. The earlier review notes
(main menu, tutorial, achievements, builds) are in git history: `git log REVIEW.md`.

## 1. Tutorial card no longer covers the crafting panel

When you open hand crafting (E), the tutorial card slides to the right of it, and back when you
close it.

## 2. Inserters: turning and seeing which way they work

- **It looked turned 90° when placed:** the preview drew the arm mid-swing (pointing sideways), but a
  placed inserter rests with its arm on the pick-up side. The preview now matches.
- **Clear direction:** while you hold an inserter, or hover one with nothing in hand, an **amber box**
  shows where it takes from and a **green arrow** shows where it drops to.
- **R turns a placed one:** with nothing in hand (Q), hover any 1-tile building (inserter, belt…) and
  press **R** (Shift+R the other way). It has to be within your farmer's reach.

**Try it:** place a chest, an inserter and the hand mill in a row; hover the inserter, press R a few
times and watch the arrow.

## 3. Getting things back off belts and buildings

- **Hold F** over a belt (nothing in hand) to pick its items up into your pockets.
- **Removing** something (right click) now gives you what it held: items on that belt tile, a
  machine's ingredients and products, a chest's contents, an inserter's hand. If your pockets are full,
  what doesn't fit is lost (I'd like your view: should removal be refused instead?).

## What's next in M8 (bigger ones, need some design first)

- Hand mill needs power (you crank it, or a water wheel); dragging items into machines.
- Irrigation trenches for early watering.
- A contracts map on its own key, with branching contracts that unlock tech, items and farmer upgrades.
  (Tab is taken by the build menu tabs; I'd suggest **C** for contracts.)
- Inserters much later; transport tiers (belts short, trucks medium, trains long).
- Removing defences and wildlife.

**One question for you:** "take out the whole defense thing": should **crop pests** (they spread in big
single-crop fields) and **contamination** (wet-mill tanks going bad) also go, or stay as factory
problems without any combat? I've removed nothing yet.
