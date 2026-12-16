# Night of 2026-12-16: feed mill

No new comments from you on the design doc. Tonight I did the next open line in the roadmap, the first
line of M13: **"Feed mill: hammermill, batch mixer, steam conditioner and pellet mill, cooler, screener with
fines recycle; species feeds for the barns"**. All of it is in, and I ticked it off.

(Skipped, as before: *Tune air freight* waits for your "later", *Bad inputs* and *Transport tiers* wait
for your pick from the options in the doc, and GodotSteam waits for the Steam App ID.)

## What's new

- **Feed mill research** (after Livestock; 60 corn meal + 40 planks + 30 bricks, or 100 RP).
- The **Animals** tab is now **Animals & feed** and has five more buildings (keys 5 to 9):
  1. **Hammermill** (2×2, $250): 5 corn → 5 corn meal. It's a better grinder for feed: no bran, more meal.
  2. **Batch mixer** (3×2, $350): makes **cattle mash** (corn meal + gluten feed), **hog mash** (corn meal +
     soybean meal) or **poultry mash** (corn meal + wheat + soybean meal). Click it to pick. It's 3 tiles
     wide, so there's room for one chute per ingredient along its back.
  3. **Pellet mill** (2×3, $450): mash + steam by pipe at the back → hot pellets. The steam conditioner is
     built in: steam softens the mash so it binds as it's pressed through the die.
  4. **Pellet cooler** (2×2, $250): hot pellets → cooled pellets (cooling is what hardens them).
  5. **Pellet screener** (2×2, $200): 6 cooled pellets → 5 **feed** out the front, and 1 **mash** out the
     back. That mash is the fines (broken bits and dust). Belt it back to the pellet mill's chute and nothing
     is wasted. That's the "fines recycle" loop.
- **Species feeds for the barns:** click a barn or coop to pick one. Each raises more than the grain
  recipe: cows give 36 milk from 3 cattle feed, steers finish in 40 s instead of 60, hogs in 20 s instead
  of 30, hens lay 6 eggs instead of 4, broilers are ready in 15 s instead of 20. The grain recipes stay
  the default, so existing farms carry on unchanged.

## How to try it

On a save with Livestock researched (F9 / Cmd+O), press **T** and research **Feed mill**, then **Tab** to
**Animals & feed**.

1. **Meal:** chute corn into a **Hammermill** (5).
2. **Mash:** belt the meal and gluten feed into a **Batch mixer** (6), one chute each along its back.
3. **Pellets:** chute the mash into the back of a **Pellet mill** (7). Pipe a Boiler's steam into its other
   back tile. Belt its front through a chute into a **Pellet cooler** (8), then the same way into a
   **Pellet screener** (9).
4. **Fines loop:** put a belt on the screener's back and run it round to the pellet mill's chute.
5. **Feed the animals:** belt the cattle feed into a Cattle barn and click the barn to pick *Feed the cows
   cattle feed*.

For hogs or poultry, click the mixer, pellet mill, cooler and screener and pick the same kind in each.
Each machine keeps its own setting, as Factorio assemblers do.

Look for: the hammermill's orange hammer tips and yellow hopper; the mixer's three weigh hoppers over a
ribbon trough; the pellet mill's ring die (holes round the rim, two rollers inside) beside its conditioner
barrel; the cooler's louvres and fan; the screener's mesh deck over a dust pan. **B** (search "feed" or
"pellet") shows the routes; **L** shows rates.

## Your calls

- **Each species needs its own line, set by clicking.** You choose the species at the mixer, and the
  pellet mill, cooler and screener each need the matching recipe picked. I chose that over making the
  machines switch themselves, because it keeps the rules simple and you can see them. If clicking four
  machines per line feels like a chore, I could make the line machines pick their recipe from whatever
  arrives.
- **Twelve new items** (mash, hot, cooled and feed for each of the three species). That's a lot of entries
  in the recipe browser. An alternative is to merge the cooler and screener into one machine, which
  removes the three "cooled pellets" items. I kept them separate because the roadmap lists both.
- **Fines come back as mash** rather than as a separate "fines" item. In a real mill, fines go back to the
  pellet mill's conditioner, so this matches, and it keeps each species' loop on its own belt.
- **Poultry mash uses wheat** (common in layer feed) so it isn't the same as hog mash. Eggshell grit and
  lysine could become optional premium versions later.
- **The Animals & feed tab is now full** (9 buildings, keys 1–9). The tab name fits, but if the rest of
  M13 needs feed-mill buildings it may want its own tab.
- **No feed contract yet.** Pellets only go to your own barns or a Market stall. A town order for cattle
  feed would give the mill a goal of its own.
- Prices and times are first guesses.

## Still open

The unit test run still prints a "resources still in use" warning at exit. It only happens in tests,
it's harmless, and it was there before tonight. The game's smoke run is clean.
