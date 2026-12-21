# Night of 2026-12-21: beet sugar, part two

No new comments from you on the design doc. The next open roadmap line was M13's **"Beet sugar: lime
kiln and carbonation, evaporators, vacuum pans, centrifugals; white sugar and molasses"** (the second half
of last night's split). It's all done tonight, so the beet line now runs from the field to white sugar.

(Skipped, as before: *Tune air freight* waits for your "later". *Bad inputs* and *Transport tiers* wait
for you to pick from the options in the doc. GodotSteam waits for the Steam App ID.)

## What's new

- A **Beet sugar** research after Sugar beets (60 dried beet pulp + 40 planks + 40 bricks, or 140 RP).
- Five new buildings on the **Sugar** tab, keys 5–9:
  5. **Lime kiln** (2×3, $400): 4 stone + 1 log → 2 **quicklime** on a belt at the front, and 6 CO2 by pipe
     at the front. With no pipe, the CO2 just goes up the stack and the kiln keeps running.
  6. **Carbonation tank** (2×3, $500): 20 raw juice (pipe, back) + 6 CO2 (pipe, **right side**) + 2 quicklime
     (chute) → 20 **thin juice** (pipe, front) + 2 **lime cake** (belt, front). One kiln burn feeds exactly
     one carbonation.
  7. **Juice evaporator** (2×3, $500): 20 thin juice (back) + 8 steam (right) → 8 **thick juice** (front) +
     12 **water** (left side). That water is clean, so you can pipe it back to the Diffuser or the slicer.
  8. **Vacuum pan** (2×2, $600): 8 thick juice (back) + 4 steam (right) → 8 **massecuite** (front).
  9. **Sugar centrifugal** (2×2, $450): 8 massecuite (back) → 4 **white sugar** (belt, front) + 3 **molasses**
     (pipe, front).
- The **Fermenter** learns *Ferment molasses* (20 molasses → 20 beer + 10 CO2, 16 s), so molasses can go on
  to ethanol through the column you already have.
- **What it pays:** 10 beets now make about 3.6 white sugar ($5 each), 2.7 molasses ($0.40 at a Liquids
  buyer) and 2 dried pulp: about $25, against $11.40 for raw juice and $10 for the beets.
- **Evaporator drawing fix:** the refinery's Evaporator (and the new juice evaporator) now turns with the
  building. Before, its three effects stayed upright when it faced east or west.

## How to try it

Press **T** and research **Sugar beets**, then **Beet sugar** (or load a save with everything unlocked).
Build last night's front end (slicer → diffuser) so you have raw juice in a pipe, plus a Boiler for steam.

1. **Lime:** quarry some stone and chop logs, and put them in a **Lime kiln** (Sugar tab, 5) by chute or
   drag-and-drop. Belt the quicklime away from the front; put a pipe on the other front tile for the CO2.
2. **Carbonate:** a **Carbonation tank** (6) with raw juice piped into its back, the kiln's CO2 piped into
   its **right side**, and the quicklime chuted into the other back tile. Thin juice comes out the front
   by pipe; lime cake on a belt.
3. **Evaporate:** a **Juice evaporator** (7): thin juice at the back, steam on the right, thick juice out
   the front. Pipe the water from its **left side** somewhere (a tank, or back to the Diffuser), or it
   stops when full.
4. **Boil and spin:** a **Vacuum pan** (8) with thick juice at the back and steam on the right, then a
   **Sugar centrifugal** (9). Belt the sugar to a Market stall and pipe molasses to a Liquids buyer, or
   click a Fermenter and pick *Ferment molasses*.

What to look for:
- The lime kiln: a round stone shaft with white lumps glowing orange, and the charging hopper at the back.
- The carbonation tank: two round tanks, muddy brown at the back and clear gold at the front, with CO2
  bubbles and an agitator bridge across each.
- The vacuum pan: a domed pan of golden massecuite with little white crystals, a vapour line and a
  blue sight glass. The centrifugal: a basket lined with a white wall of sugar, molasses dark at the rim.
- Grey right-side stubs (steam, CO2) and the amber left-side stub on the juice evaporator.
- White sugar on belts shows as three little sugar cubes.

**B** (search "sugar" or "molasses") shows the routes, and **L** shows rates.

## Your calls

- **Limestone is plain stone for now.** You asked last time whether limestone should be a new rock
  deposit or bought in; you hadn't answered, so the Lime kiln burns the stone you already quarry. That
  means stone (and the kiln's log) are hand-gathered, about 0.8 stone a second for one carbonation line.
  Options: (a) a **Limestone** deposit on the map plus a quarry machine, (b) a **lime supply** you buy
  in (like the hexane supply tank), or (c) leave it. I lean to (b) for now and (a) when quarries come.
- **The juice evaporator is its own building** in the Sugar tab, not the refinery Evaporator. Research
  can only gate a building once, so reusing it would have meant Beet sugar either needs Syrup refining
  first or steals its unlock. The drawing is shared.
- **Simplified chemistry:** quicklime goes straight into the carbonation tank (no slaking to milk of
  lime), first and second carbonation are one step, and there's one massecuite strike (real plants boil
  A, B and C sugars and re-melt the low grades). Happy to split any of these if you want more steps.
- **Lime cake** only sells at a Market stall ($1). Farmers spread it on acid soils; it could raise field
  fertility through the Manure spreader if you'd like.
- **No sugar contract yet.** A town that buys white sugar (bakeries, a confectioner) would give the line
  a goal. Want one?
- Prices, times and yields are first guesses.

## Still open

The unit test run still prints "ObjectDB instances leaked" and "resources still in use" at exit. It only
happens in tests and is harmless (it was there before). The game's smoke run is clean.
