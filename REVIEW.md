# Night of 2026-12-07: crush orders

No open comments from you on the design doc. Tonight I did the last M11 line, **"Crush orders:
meal and refined oil buyers, lecithin"**, and ticked it in the roadmap. That finishes M11.

(I skipped the same lines as last night: *Tune air freight* waits for your "later", *Bad inputs*
and *Transport tiers* wait for your pick from the options in the doc, and GodotSteam waits for the
Steam App ID.)

## What's new

- **Two crush orders** on the contracts map (C):

  | Contract | Opens after | Route | Wants | Pays |
  | --- | --- | --- | --- | --- |
  | Meal for the feed mills | Farm shop | Truck → Millbrook's depot | 120 soybean meal, 40 canola meal, 40 sunflower meal | $6,000, 220 RP, 60 soybeans |
  | Salad oil and lecithin for Kingsport | Meal for the feed mills + Kingsport's ethanol order | Train → Kingsport's goods yard | 40 salad oil drums, 30 lecithin | $18,000, 500 RP, 40 canola seed, 40 sunflower seed |

- **Salad oil drum.** The drum filler has a new recipe, *Fill a salad oil drum* (20 RBD oil → 1
  drum, 2 s). It's unlocked by Edible oil refining. A drum sells for $24 at a market stall, a bit
  more than the $18 that 20 units of RBD oil fetch at the Liquids buyer.
- **Bug fix:** *Open for business* ("finish your first contract") had needed *every* contract
  since an early night. Someone bumped both contract achievements together each time contracts were
  added. It now unlocks after the first contract again. A test guards it.

## How to try it

Use a late save that has Edible oil refining, Fermentation and Railways, and has Farm shop done
(F9 or Cmd+O to load).

1. **C**: the contracts map has two new boxes at the right-hand end: *Meal for the feed mills*
   (truck icon) and, after it, *Salad oil and lecithin for Kingsport* (wagon icon).
2. **Meal:** load soybean, canola and sunflower meal into a truck stop whose destination is
   Millbrook. Watch the contract's counts go up as trucks unload at the depot.
3. **Oil:** pipe your deodorizer's RBD oil into a **Drum filler** (Fluids tab). Click it and
   pick *Fill a salad oil drum*. Drums come out the front onto a belt. Dry the degummer's wet gums
   for **lecithin**, as before.
4. Load the drums and lecithin into a train with Kingsport's goods yard in its schedule.
5. **B** (planner): search "Salad oil drum" to see the chain back to the fields.

## Your calls

- **"Buyers" are one-time contracts.** Tonight's work adds orders, not new standing buyers. Meals
  and lecithin still sell any time at a market stall ($3–8), and RBD oil at the Liquids buyer.
  Would you like a repeating order, like a feed mill that buys meal at a set price every minute? I
  could build that as a new building next.
- **The drum filler comes with Fermentation**, not with Edible oil refining. A building can only be
  unlocked by one technology here. Most players will have Fermentation by then (the Kingsport ethanol
  order needs it), but a crush-first player could get stuck on the oil order. If you'd like, I can
  add a separate "Oil drum filler" building under Edible oil refining.
- **Still open from last night:** should canola meal go into cattle feed and sunflower meal into pig
  feed? Do you want a sunflower dehulling step, with the hulls as boiler fuel?
- Amounts and rewards are guesses sized against the other train orders (Kingsport ethanol pays
  $9,000, Brightwater $14,000).

## Still open

The unit test run still prints a "resources still in use" / leaked-instances warning at exit. It
only happens in tests, it's harmless, and it was there before tonight. The game's smoke run is clean.
