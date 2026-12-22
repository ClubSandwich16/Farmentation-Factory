# Night of 2026-12-22: potatoes, part one

No new comments from you on the design doc. The next open roadmap line was M13's **"Potatoes: steam
peeler, cutter, blancher, fryer, freezer; potato starch from cutting water"**. That's too much for one
night, so I split it like the beet line. Tonight: the crop, the peeler, the cutter and starch recovery.
The blancher, fryer and freezer are a new unchecked line right under it.

(Skipped, as before: *Tune air freight* waits for your "later". *Bad inputs* and *Transport tiers* wait
for you to pick from the options in the doc. GodotSteam waits for the Steam App ID.)

## What's new

- **Potatoes**, a seventh crop (P cycles to it). 7 a tile (corn 3, beets 6), 100 s to ripen, fastest
  in spring, dormant in winter.
- A **Potatoes** research after Refining (50 flour + 50 planks + 30 bricks, or 100 RP). It comes with 20
  potatoes to plant.
- A new **Potatoes** tab (after Sugar) with three buildings, keys 1–3:
  1. **Steam peeler** (2×2, $400): 10 potatoes + 4 steam (pipe, back) → 8 **peeled potatoes** (belt,
     front) + 2 **potato peel** (belt, **back**). It's the first machine with a pipe *and* a belt on its
     back, so the steam goes into one back tile and the peel comes out of the other.
  2. **Strip cutter** (2×2, $300): 8 peeled potatoes + 8 water (pipe, back) → 8 **potato strips** (belt,
     front) + 8 **cutting water** (pipe, front).
  3. **Starch cyclone** (2×2, $350): 16 cutting water (back) → 1 **potato starch** (belt, front) + 14
     **water** (pipe, front). That water is plain water, so you can pipe it back to the cutter.
- The **Pig barn** learns *Raise a hog on corn and potato peel*.
- **What it pays:** 10 potatoes make 8 strips ($2 each at a Market stall for now), 2 peel and half a
  starch ($5). That's about $20.50, against $10 for the potatoes.
- **Planner fix:** **B** no longer thinks water can be made by a machine just because the cyclone gives
  some back. Water stays a raw input.

## How to try it

Press **T** and research **Potatoes** (or load a save with everything unlocked). Plant the 20 potatoes
with **P** (press P again to cycle to Potatoes). You need a Boiler for steam and a water pump.

1. **Peel:** a **Steam peeler** (Potatoes tab, 1). Pipe steam into **one** of its back tiles and put a
   belt leading away from the **other** back tile for the peel. Chute potatoes in. Peeled potatoes go out
   the front on a belt.
2. **Cut:** chute the peeled potatoes into a **Strip cutter** (2) with water piped into its back. Belt
   the strips away from one front tile and put a pipe on the other for the cutting water.
3. **Recover starch:** pipe the cutting water into a **Starch cyclone** (3). Belt the starch away, and
   pipe the clean water from its front back into the cutter's water line.
4. Sell strips and starch at a **Market stall**. Click a **Pig barn** and pick *potato peel* to feed the
   peel to the pigs.

What to look for:
- The crop: a bushy mound of leaves, small white-and-yellow flowers just before it's ripe, then the tops
  yellow and a brown tuber shows at the soil.
- The steam peeler: a round grey pressure vessel with clamp lugs, a little gauge, and a steam puff at
  the back (where the peel comes out).
- The strip cutter: a blue water tank with potatoes in it, a pipe to a square knife grid at the front,
  and pale strips fanning out.
- The starch cyclone: three small cones on a blue manifold, with a tray of white starch at the front.
- New icons: a brown potato (peeled ones are pale yellow) and a fanned bundle of strips.
- The tab bar now has 18 tabs. I checked it still fits at 1600×900; tell me if it's tight on your Mac.

**L** shows rates; **B** (search "potato") shows the routes.

## Your calls

- **The water loop needs a little fresh water.** Each loop loses about 1 water per 8 strips (it leaves with
  the starch), so the cutter's pipe needs a small fresh supply too. A cyclone takes 16 cutting water a
  spin and a cutter makes 8, so **the first spin waits for two cuts**, and one cyclone keeps up with two
  cutters. Should the cyclone take smaller batches?
- **Potato starch is its own item**, not the wet mill's corn starch. Right now it only sells at a Market
  stall ($5, corn starch is $6). Should it count as starch for the jet cooker, or go to a buyer (paper
  mill, a food contract)?
- **Steam peeling only:** real plants also use abrasive (roller) peelers for small batches. I left it out.
- **Strips are the interim product.** When the fryer arrives, strips become fries. Then the price of raw
  strips should probably come down.
- Prices, times and yields are first guesses.

## Still open

The unit test run still prints "ObjectDB instances leaked" and "resources still in use" at exit. It only
happens in tests and is harmless (it was there before). The game's smoke run is clean.
