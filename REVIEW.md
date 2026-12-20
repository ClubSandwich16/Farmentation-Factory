# Night of 2026-12-20: sugar beets, part one

No new comments from you on the design doc. The next open roadmap line was M13's **"Sugar beets:
diffuser, lime kiln and carbonation, evaporators, vacuum pans, centrifugals, pulp dryer"**. That is two
nights of work, so I split it. Tonight: the beet crop and the front of the factory (slicing, diffusion,
pulp). I added the rest as a new unchecked line under it: *lime kiln and carbonation, evaporators,
vacuum pans, centrifugals; white sugar and molasses*.

(Skipped, as before: *Tune air freight* waits for your "later". *Bad inputs* and *Transport tiers* wait
for you to pick from the options in the doc. GodotSteam waits for the Steam App ID.)

## What's new

- **Sugar beets, a sixth crop.** P cycles to them. 6 beets a tile (corn gives 4) but 110 s to ripen
  (corn 90 s). They like moist soil, grow fastest in summer and stop in winter. On the field they're a
  low rosette of broad leaves, and the pale top of the root shows when they're ripe.
- **Sugar beets research** (after Refining; 60 flour + 40 planks + 30 bricks, or 100 RP). It comes with
  20 beets to plant.
- A new **Sugar** tab after Mills, keys 1–4:
  1. **Beet washer-slicer** (2×2, $250): 10 beets + 4 water (pipe, back) → 10 **cossettes** (thin strips).
  2. **Diffuser** (2×4, $500): 10 cossettes + 12 water (back) → 16 **raw juice** by pipe at the front, and
     6 **wet pulp** on a belt at the front.
  3. **Pulp press** (2×2, $300): 6 wet pulp → 3 **pressed pulp** (belt, front) + 6 **press water** (pipe, front).
  4. **Pulp dryer** (3×2, $400): 3 pressed pulp + 2 steam (back) → 2 **dried beet pulp**.
- **Press water recycle:** click the Diffuser and pick *with press water*. It then takes 6 water at the
  back and 6 press water on its **right side** and makes **18** juice instead of 16. That's how real
  factories do it: press water still holds sugar.
- **Cattle barn** learns *Feed the cows beet pulp*.
- Raw juice sells at a **Liquids buyer** ($0.30) until the sugar end exists.
- **Menu fix:** on the Logistics tab the ten building buttons were wider than the window, so the menu slid
  right and Storage, Hoe and Plant were off screen. The menu now stays centred and everything fits,
  including the new 17th tab.

## How to try it

Press **T** and research **Sugar beets** (or load a save with everything unlocked).

1. **Grow:** H to hoe a field, P until it says *Sugar beets*, plant, wait (or 4x speed with +), harvest.
2. **Slice:** place a Beet washer-slicer (Sugar tab, 1). Pipe water into one back tile and chute beets into
   the other.
3. **Diffuse:** belt the cossettes through a Chute into a **Diffuser** (2), with water piped into its back.
   Put a belt on one front tile (wet pulp) and a pipe or tank on the other (raw juice), then pipe the juice
   to a Liquids buyer.
4. **Pulp:** chute the wet pulp into a **Pulp press** (3). Belt the pressed pulp into a **Pulp dryer** (4)
   with steam piped into its back (Boiler). Pipe the press water back to the Diffuser's right side and
   click the Diffuser to pick *with press water*.

What to look for:
- The diffuser: a long trough with two zigzag screws. The liquid goes from blue at the front (fresh water)
  to brown at the back (sweet juice), with cossette strips riding the screws.
- The washer-slicer: a blue wash flume with bobbing beets, and a round slicing drum at the front.
- The pulp press: a round, perforated basket with a spiral screw. The dryer: a rotary drum on two rings,
  with a burner flame at one end.
- On the Logistics tab, all ten buttons plus Hoe and Plant now fit, and Storage is visible again.

**B** (search "beet" or "raw juice") shows the routes, and **L** shows rates.

## Your calls

- **The diffuser's juice runs out the front.** In a real slope diffuser the juice leaves at the back
  (where the cossettes go in) and the pulp leaves at the front. The game's ports put fluid out at the front
  only, so juice and pulp both leave at the front. I can add a "fluid out the back" port if you'd like it
  to be true to life.
- **Raw juice is cheap on purpose.** The line only beats selling beets by about 14% today ($11.40 vs $10 per
  10 beets). It should pay properly once raw juice becomes white sugar and molasses next time. If you'd like
  beets to pay more now, I can raise raw juice to $0.40.
- **Washing and slicing are one building.** Real factories have a beet washer, stone catcher and slicer. I
  combined them, like the egg washer-candler. Tare soil and beet tails are left out.
- **What's next:** the lime kiln (limestone → lime and CO2), carbonation tanks (juice + milk of lime + CO2 →
  thin juice + lime mud), evaporators (reuse the existing Evaporator?), vacuum pans and centrifugals (white
  sugar + molasses). Molasses could feed the Fermenter or the cows. Do you want limestone as a new rock
  deposit, or bought in?
- Prices, times and yields are first guesses.

## Still open

The unit test run still prints "ObjectDB instances leaked" and "resources still in use" at exit. It only
happens in tests and is harmless (it was there before). The game's smoke run is clean.
