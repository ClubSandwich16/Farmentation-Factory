# Night of 2026-12-26: stopped-machines list (X)

You left no new comments on the design doc. **Every unchecked roadmap line still needs a pick from you**
(see *Your calls* below). So tonight I built a tool that changes no rules and that you can see: a list of
every machine that has stopped, and why, with a button that takes you there.

## What's new

- **Press X** (or click the new **⚠ N stopped (X)** button under *Settings*). The button only shows while
  something is stopped. A panel on the left lists every machine that has stood still for **3 seconds or
  more**. Machines of one kind stopped for the same reason share a line:

  | Badge | Kind | Example line |
  | --- | --- | --- |
  | green | Contaminated | *Fermenter · Contaminated* / Contaminated: click it and press Clean |
  | yellow | No power | *Hand mill · No power* / Needs turning (crank it or join it to a water wheel) |
  | red | Backed up | *Grinder · Backed up* / Output full: Flour is backing up |
  | blue | Starved | *2× Grinder · Starved* / Waiting for Wheat |

  It lists them in that order (the ones that need you first), with bigger groups first inside each kind.
  It updates once a second while open.
- **Show** moves the camera to the machine and rings it in yellow for 3 seconds. Press it again to go to
  the next machine in that group. Walk (WASD) to bring the camera back to the farmer.
- The reasons are the same words as the hover card's *Stopped:* line. Nothing about how machines work
  has changed.

## How to try it

1. Load a big save. Press **X**. Click **Show** on a line, look at the yellow ring, then press **Show**
   again to step through the rest of that group.
2. Or in a new game: place two grinders and leave them empty. After 3 seconds, **⚠ 2 stopped (X)**
   appears under Settings. Click it to see *2× Grinder · Starved: Waiting for Wheat*. Drop wheat in one
   and watch it leave the list.

## Worth your eye

- **3 seconds** is the cut-off for "stopped". A machine fed slowly by a chute that waits 4 s between
  crafts will come and go from the list. If that's noisy in a real factory, I can raise it to 10 s or
  show only machines that were idle most of the last half-minute. It's one constant
  (`MachineReport.STOPPED_AFTER_TICKS`).
- **Key X**: it was free and easy to reach. Say if you'd rather have another key.
- Machines you placed but haven't hooked up yet show as *Starved*. I think that's right (it's a to-do
  list), but tell me if you'd want a way to hide them.

## Your calls (unchanged, and they block the roadmap)

- *Bad inputs have consequences* (M8): pick from options 1–4 in the doc.
- *Transport tiers* (M8): pick from options 1–4 in the doc (I lean to 1, belt upkeep by length).
- *GodotSteam* (M7): needs your Steam App ID.
- The two price slips from Dec 24: corn flour ($3, less than the grits it's ground from) and liquid egg
  (breaking eggs loses $9.80 a craft). Say the word and I'll re-price them.
- Or add a new milestone (M14). Until then I'll keep to tools and fixes like tonight's.

## Still open

The unit test run still prints "ObjectDB instances leaked" and "resources still in use" at exit. It's
harmless and only happens in tests. The smoke run is clean.
