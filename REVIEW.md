# Night of 2026-12-19: corn dry mill

No new comments from you on the design doc. The next open roadmap line was M13's **"Corn dry mill:
tempering, degerminator, grits, corn flour and germ"** (the half I split off last night). I built all
five parts tonight.

(Skipped, as before: *Tune air freight* waits for your "later". *Bad inputs* and *Transport tiers* wait
for you to pick from the options in the doc. GodotSteam waits for the Steam App ID.)

## What's new

- **Corn dry mill research** (after Flour mill; 60 corn meal + 40 planks + 30 bricks, or 90 RP).
- Two new buildings on the **Mills** tab, keys 5 and 6:
  5. **Degerminator** (2×3, $400): 10 tempered corn → 7 **tail stock** out the front (clean endosperm
     pieces) + 3 **through stock** out the back (germ and hull that fell through the screen).
  6. **Gravity table** (2×2, $250): 6 through stock → 2 **germ** out the front + 4 **hominy feed** out the back.
- Machines you already have from the flour mill learn new recipes (click to pick):
  - **Tempering bin**: *Temper corn* (10 corn + 3 water by pipe → 10 tempered corn).
  - **Plansifter**: *Sift tail stock* → 5 **corn grits** out the front, 2 **corn flour** out the back.
  - **Reduction rolls**: *Grind grits into corn flour* (5 → 5), if you'd rather have flour than grits.
  - **Cattle barn**: *Feed the cows hominy feed* (8 + 20 water → 22 milk + 2 manure).
- The whole line: corn → Tempering bin → Degerminator → (front) Plansifter → grits + corn flour;
  (back) Gravity table → germ to the Dryer and Screw press for corn oil, hominy feed to the cows or market.
- 10 corn now makes **$38** of products (5 grits, 2 corn flour, 1 germ, 2 hominy feed), against $30
  through the Hammermill and $25 through the Grinder.

## How to try it

Press **T** and research **Corn dry mill** (it needs Flour mill first; or load a save that has it with
F9 / Cmd+O).

1. **Temper:** place a Tempering bin (Mills tab, 1), click it and pick *Temper corn*. Pipe water into one
   back tile and chute corn into the other.
2. **Degerminate:** belt the tempered corn through a Chute into a **Degerminator** (Mills tab, 5). Put a
   belt on its front for tail stock and another on its back for through stock.
3. **Sift:** chute the tail stock into a Plansifter (3), click it and pick *Sift tail stock*. Grits come out
   the front, corn flour out the back.
4. **Germ:** chute the through stock into a **Gravity table** (6). Germ comes out the front: belt it to a
   Dryer, then a Screw press for corn oil. Hominy feed comes out the back.
5. Optional: click Reduction rolls (4), pick *Grind grits into corn flour*, and feed it grits.

What to look for:
- The degerminator: a long grey screened drum with dark ridges (the cone rotor), a blue motor at the
  back and a yellow tail gate at the front, where the tail stock leaves. It turns with R.
- The gravity table: a pale tilted deck with diagonal riffles, gold germ gathering in one corner and brown
  bran in the other, with a little drive wheel on the side.

**B** (search "grits" or "tail stock") shows the routes, and **L** shows rates.

## Your calls

- **Grits at $5.** At my first guess ($4) the four-machine line beat the one-machine Hammermill by only
  10%, so I raised grits to $5. Grits sell at the Market stall only for now. A brewery order for
  brewer's grits (or a town that buys corn flour) would give the line a real customer. Want one?
- **Germ is the wet mill's germ.** Real dry-mill germ is drier and is usually pressed, not solvent
  extracted. I reused the existing germ item so it joins the Dryer → Screw press line you already have.
  It could become its own "dry-milled germ" that skips the Dryer.
- **One grits size.** Real dry mills sort flaking grits, brewer's grits, coarse meal, fine meal and
  flour. I kept two products (grits and corn flour) so the Plansifter stays one click. More sizes could
  come later as extra Plansifter recipes.
- **Through stock goes straight to the table.** Real mills dry, cool and aspirate the stock first. I
  folded that into the Gravity table so the line stays at two new buildings. The Mills tab now has 6 of
  its 10 slots filled.
- Prices, times and yields are first guesses.

## Still open

The unit test run still prints "ObjectDB instances leaked" and "resources still in use" at exit. It only
happens in tests and is harmless (it was there before tonight). The game's smoke run is clean.
