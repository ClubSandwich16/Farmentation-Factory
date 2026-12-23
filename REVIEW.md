# Night of 2026-12-23: potato fries

No new comments from you on the design doc. The next open roadmap line was M13's **"Potato fries:
blancher, fryer, freezer; frozen fries"**, the second half of last night's potato split. It's done in one
night, so there's no remainder line.

(Skipped, as before: *Tune air freight* waits for your "later". *Bad inputs* and *Transport tiers* wait
for you to pick from the options in the doc. GodotSteam waits for the Steam App ID.)

## What's new

- A **Potato fries** research after Potatoes (60 potato strips + 40 planks + 40 bricks, or 120 RP).
- Three new buildings on the **Potatoes** tab, keys 4–6:
  4. **Blancher** (2×3, $350): 8 potato strips + 4 steam (pipe, back) → 8 **blanched strips** (belt,
     front), 3 s.
  5. **Fryer** (2×3, $500): 8 blanched strips + 2 **refined vegetable oil** (pipe, back) → 8
     **par-fried fries**, 4 s. Click it and pick *beef tallow* to fry in 3 tallow from the rendering
     cooker instead.
  6. **Spiral freezer** (3×3, $600): 8 par-fries → 8 **frozen fries**. On its own it takes 10 s. Click it
     and pick *liquid CO2* to freeze in 3 s with 2 liquid CO2 piped into its back.
- **What it pays:** 8 strips ($16 at a Market stall) become 8 frozen fries ($32) for 2 oil ($1.80) and a
  little steam. Blanched strips sell for $2 and par-fries for $3, so a half-built line still earns.

## How to try it

Press **T** and research **Potato fries** (or load a save with everything unlocked). You need the
potato front end from last night making strips, a Boiler for steam, and either an oil refinery line
(for refined vegetable oil) or a rendering cooker (for tallow).

1. **Blanch:** a **Blancher** (Potatoes tab, 4). Pipe steam into its back, chute strips in, and belt the
   blanched strips away from the front.
2. **Fry:** chute them into a **Fryer** (5) with refined vegetable oil piped into its back. No oil
   refinery yet? Click the fryer, pick *Par-fry in beef tallow* and pipe tallow in instead.
3. **Freeze:** chute the par-fries into a **Spiral freezer** (6). It works with nothing else, slowly.
   If you have a CO2 compressor, click the freezer, pick *liquid CO2* and pipe it in: about three times
   faster.
4. Sell the frozen fries at a **Market stall**.

What to look for:
- The blancher: a long steel tunnel with a mesh belt, pale strips riding along it and steam puffing out
  of vents on one side.
- The fryer: a long kettle of golden oil with dark paddle bars across it, bubbles, a round exhaust stack
  on top, and golden fries at the front end.
- The spiral freezer: a white insulated box with a pale-blue drum and a belt spiralling round it,
  golden fries on the spiral, frost specks, and a chill fan in one corner.
- New icons: blanched strips are pale, par-fries golden, and frozen fries come as a frosty blue bag
  with fries in a window.
- I rendered all three machines in all four facings to check they turn properly.

**L** shows rates; **B** (search "fries") shows the routes.

## Your calls

- **Strips still sell for $2**, the same as blanched strips. Last night I suggested lowering raw strips
  once fries existed. I left the price alone: say if you want strips at $1 so the fry line matters more.
- **No buyer yet for frozen fries** other than the Market stall. A frozen-food order (a town that buys
  fries by truck or train) would fit well. Want that as a roadmap line?
- **Two fats, two freezes.** The fryer takes vegetable oil or tallow, and the freezer runs alone or with
  liquid CO2. Real plants use mechanical (ammonia) refrigeration for spiral freezers and CO2 or nitrogen
  for tunnel freezers. I put both on one machine to keep the tab short. Should they be separate machines?
- **No fryer by-products.** Real fryers lose oil and throw off crumbs and fines. I left that out.
- Prices, times and amounts are first guesses.

## Still open

The unit test run still prints "ObjectDB instances leaked" and "resources still in use" at exit. It only
happens in tests and is harmless (it was there before). The game's smoke run is clean.
