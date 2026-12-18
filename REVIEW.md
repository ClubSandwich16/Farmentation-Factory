# Night of 2026-12-18: dry-grind ethanol

No new comments from you on the design doc. The next open roadmap line was M13's **"Corn dry mill and
dry-grind ethanol with backset, decanter, stillage evaporator and corn oil"**. That's two plants, so I
split it. Tonight I built **dry-grind ethanol** with all four named parts: backset, decanter, stillage
evaporator and corn oil. The **corn dry mill** (degerminator, grits, corn flour) is now its own unchecked
line right below in the doc.

(Skipped, as before: *Tune air freight* waits for your "later". *Bad inputs* and *Transport tiers* wait
for you to pick from the options in the doc. GodotSteam waits for the Steam App ID.)

## What's new

- **Dry-grind ethanol research** (after Fermentation; 60 distillers grains + 40 planks + 40 bricks, or 150 RP).
- Four new buildings on the **Fermentation** tab, keys 6 to 9:
  6. **Slurry tank** (3×2, $300): corn meal by chute + water by pipe at the back → corn mash out the front.
     Click it and pick *backset*: it then uses less fresh water and takes 8 thin stillage on its right side.
  7. **Decanter centrifuge** (3×2, $450): whole stillage in the back. Wet cake comes out the front on a belt
     and thin stillage out the front by pipe.
  8. **Stillage evaporator** (2×3, $500): thin stillage at the back + steam on the right → stillage syrup.
  9. **Corn oil centrifuge** (2×2, $350): syrup in → de-oiled syrup out the front, crude corn oil out the left.
- Machines you already have learn new recipes (click to pick):
  - **Jet cooker**: *Cook corn mash* with steam into liquefied mash.
  - **Fermenter**: *Ferment corn mash* into the same beer the column already distils.
  - **Dryer**: *Dry wet cake with syrup* into distillers grains.
- The whole loop: corn → Grinder or Hammermill → Slurry tank → Jet cooker → Fermenter → Distillation column
  → Decanter → (thin stillage: some back to the slurry tank, the rest to the evaporator → oil centrifuge)
  → Dryer with the wet cake.
- 20 whole stillage now makes **4 distillers grains + about 0.5 crude corn oil**, against 2 distillers
  grains if you dry it whole. The corn oil goes into the oil chain you already have.

## How to try it

Press **T** and research **Dry-grind ethanol** (or press F9 / Cmd+O to load a save that has Fermentation).
You'll need a Boiler for steam.

1. **Mash:** grind corn into corn meal with a Grinder. Belt it through a Chute into the back of a **Slurry
   tank** (Fermentation tab, 6), and pipe water into another back tile. Corn mash comes out the front.
2. **Cook and ferment:** pipe the mash into a Jet cooker (steam on its right side). Click the cooker and pick
   *Cook corn mash*. Then pipe it into a Fermenter, click it, and pick *Ferment corn mash*. Then pipe it
   into a Distillation column, as before.
3. **Stillage:** pipe the column's left-side whole stillage into a **Decanter** (7). Put a belt on one front
   tile for the wet cake and a pipe on another for the thin stillage.
4. **Backset:** run a branch of the thin-stillage pipe to the Slurry tank's right side, then click the tank
   and pick *backset*.
5. **Syrup and oil:** pipe the rest into a **Stillage evaporator** (8, steam on its right) and on into a
   **Corn oil centrifuge** (9). Pipe the corn oil from its left side to a tank or the Liquids buyer.
6. **Dry:** click a Dryer, pick *Dry wet cake with syrup*, chute in the wet cake and pipe the de-oiled syrup
   into its back.

What to look for:
- The slurry tank: a creamy round tank with a mixer bridge and a yellow meal hopper.
- The decanter: a long tapered bowl with a blue motor at one end and brown cake at the narrow end.
- The oil centrifuge: a disc stack with a gold drop of oil on its left side, where the oil leaves.

**B** (search "mash" or "stillage") shows the routes, and **L** shows rates.

## Your calls

- **Backset's reward is small.** It saves 8 fresh water per batch and takes load off the evaporator, so you
  need less steam. But less syrup means some wet cake can't be dried; that cake sells at a Market stall
  ($2). Real plants recycle backset mainly for water and nutrients. If you'd like a clearer prize (e.g.
  backset mash ferments faster), say so.
- **No condensate.** The real evaporator gives back clean water. I left that out so an unpiped water
  outlet can't jam the evaporator. Tell me if you'd rather have it as a second output that you pipe back
  to the slurry tank.
- **Three click-to-pick steps** (jet cooker, fermenter, dryer) reuse machines you already have instead of
  adding three more buildings. The Fermentation tab now has 9 of its 10 slots filled. The alternative is
  separate "dry-grind" buildings, which would need their own tab.
- **Same beer, same column.** Corn mash beer joins the wet-mill beer. The column still makes 6 ethanol per
  20 beer either way.
- Crude corn oil from the syrup is the same fluid as the corn oil from germ. In real life it's lower grade
  (sold mostly for biodiesel and feed). It could become its own fluid later.
- Prices, times and yields are first guesses.

## Still open

The unit test run still prints a "resources still in use" warning at exit. It only happens in tests and
is harmless (it was there before tonight). The game's smoke run is clean.
