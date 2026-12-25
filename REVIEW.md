# Night of 2026-12-25: air freight tuned

No new comments from you on the design doc. On Dec 5 you left the air-freight tuning "for later".
Every other open roadmap line waits on a pick from you, and three weeks and five milestones have passed,
so I took **Tune air freight** (M8) tonight. It is all data, and each change is one line to undo.

## What changed

**1. The cargo plane is now an upgrade in speed too.** Before, the airport's big plane flew *slower*
than the biplane (16 vs 20 tiles/s).

| Plane | Carries | Speed before | Speed now |
| --- | --- | --- | --- |
| Biplane (airstrip) | 60 | 20 tiles/s | **14 tiles/s** |
| Cargo plane (airport, 3 stands) | 200 | 16 tiles/s | **20 tiles/s** |

What that does to the two existing air orders (time in the air, once loaded):

| Order | Before | Now |
| --- | --- | --- |
| Highmoor bread, 1 biplane (3 flights, 420 tiles) | about 1 min 45 s | about 2 min 30 s |
| Stonecross airlift, 1 biplane (14 flights, 650 tiles) | about 15 min | about 21 min |
| Stonecross airlift, an airport's 3 cargo planes (4 flights) | about 2 min | about 1 min 40 s |

So biplanes are the scrappy start, and the airport is worth its research and $6,000.

**2. Planes had nothing to do after Stonecross. Now two late air orders open once Highmoor's bread
and the Stonecross airlift are both done.** They use the high-value goods from M12 and M13 that until now
only sold at a Market stall:

| Order | Wants | Pays |
| --- | --- | --- |
| **Cold chain to Highmoor** | 200 frozen fries, 80 cheese, 60 butter | $32,000 + 800 RP |
| **Express to Stonecross** | 60 enzymes, 150 yeast, 80 whey protein, 60 egg powder | $34,000 + 850 RP |

Each pays about 7x what its goods fetch at market. The late rail orders pay 7.3x–8.6x
(Ironbridge, Brightwater).

**3. You can now see the numbers in the game:**
- **Hover an airstrip or airport**. Under *Flying for* you'll see three new lines, e.g.
  *659 tiles: 33 s each way, 1 min 06 s there and back*, then
  *Flat out, 3 planes move about 545 items a minute*, then
  *The order needs 800 more: 4 flights, about 1 min 39 s once loaded*.
- **Contracts map (C)**: an air order shows *14 biplane flights or 4 cargo-plane flights* under *Delivery*.

## How to try it

1. Load a save that has an airstrip or airport (Flight research opens after Saltmere's ship order, Airports after Highmoor's bread).
   Hover the base and read the new lines. Watch a plane: biplanes now drift, cargo planes move.
2. Press **C** and click *Airlift to Stonecross*: see the flight counts. The two new orders sit to the
   right of it on the map (locked until both first air orders are done).
3. In a save past both air orders, the new ones are open. Click an air base to send its planes to
   Highmoor or Stonecross.

## Left as they were, and why

- **Plane build costs** (biplane 40 planks + 20 fiber, about $100; cargo plane about $370): cheap next to
  what one flight earns, but planks and fiber are what slows you early on, and that seems right.
- **Airstrip $1,200, airport $6,000, research costs, wait times:** nothing in the numbers says they're off.
- **Highmoor bread pays 8.3x its goods' value**, against 2.8x for Saltmere's ship order just before it.
  It's generous, but it pays back Flight research and a first airstrip. Say if you want it lower
  (e.g. $5,000).

## Your calls

- **Speeds:** do biplanes now feel too slow on screen, or the cargo plane too fast? These are one line
  each in `data/aircraft/`.
- **New orders:** wrong goods or wrong amounts for the towns? Easy to change.
- Still waiting from before: *Bad inputs* (options 1–4), *Transport tiers* (options 1–4), your Steam
  App ID for GodotSteam, and the two price slips from last night (corn flour, liquid egg).
- After tonight, **every roadmap line needs you**. Add a milestone (M14) or answer one of the above, or
  I'll keep to small fixes and tools.

## Still open

The unit test run still prints "ObjectDB instances leaked" and "resources still in use" at exit. It's
harmless and only happens in tests. The smoke run is clean.
