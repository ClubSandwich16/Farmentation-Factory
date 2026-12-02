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

## 4. Wildlife and defences are gone

No more boars and deer, fences, gates, traps or scare turrets, and the Defense tab is gone. **Pests**
and **contamination** stay as factory problems, as you said. The **sprayer** (pest control) moved to
the **Farming** tab. Your old saves load fine: any fences/traps in them are dropped.

**Try it:** F1 settings now only has *Pests in crops* and *Contamination* switches.

## What's next in M8 (bigger ones, need some design first)

- Hand mill needs power (you crank it, or a water wheel); dragging items into machines.
- Irrigation trenches for early watering.
- A contracts map on its own key, with branching contracts that unlock tech, items and farmer upgrades.
  (Tab is taken by the build menu tabs; I'd suggest **C** for contracts.)
- Inserters much later; transport tiers (belts short, trucks medium, trains long).

**Housekeeping note:** the unit test run prints a "298 ObjectDB instances were leaked at exit" warning.
It's been there since the sound work (harmless, test-only; the game itself exits clean). I'll track it
down on a quiet night.
