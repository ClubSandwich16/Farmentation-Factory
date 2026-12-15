# Night of 2026-12-15: eggs

No new comments from you on the design doc. Tonight I did the next open line in the roadmap,
**"Eggs: washer-candler, breaker (shells to layer feed), egg pasteurizer, egg powder"**, and ticked it off.
That finishes M12 (Animals).

(Skipped, as before: *Tune air freight* waits for your "later", *Bad inputs* and *Transport tiers*
wait for your pick from the options in the doc, and GodotSteam waits for the Steam App ID.)

## What's new

- **Egg products research** (after Milk powders; 60 eggs + 40 planks + 30 bricks, or 120 RP).
- The **Dairy** tab is now called **Dairy & eggs** and has three more buildings:
  1. **Egg washer-candler** (2×2, $300, key 7): water by pipe at the back. 12 eggs → 10 **graded eggs**
     (cartons) out the front, 2 **cracked eggs** out the back. ("Candling" is shining a light through an
     egg to spot cracks.)
  2. **Egg breaker** (2×2, $350, key 8): 6 cracked eggs → 12 **liquid egg** by pipe out the front and
     1 **eggshells** on a belt out the front. Click it to break whole eggs instead.
  3. **Egg pasteurizer** (2×3, $400, key 9): 20 liquid egg + steam on its right side → 20 **pasteurized egg**.
- **Spray dryer** has a third recipe, *Spray-dry liquid egg*: 40 pasteurized egg → 4 **egg powder**.
- **Shells to layer feed:** click a Chicken coop and pick *Feed the hens corn and shell grit*
  (4 corn + 1 eggshells): 5 eggs instead of 4. That closes the loop the roadmap asked for.
- Eggs have their own egg icon now (they used the pellets icon before).

## How to try it

On a save with Milk powders researched (F9 / Cmd+O), press **T** and research **Egg products**, then
**Tab** to **Dairy & eggs**.

1. **Grading:** belt a Chicken coop's eggs into a chute and into an **Egg washer-candler** (7). Pipe water
   into one of its back tiles and put a belt on the other back tile for cracked eggs; put a belt on its
   front for the cartons. Send cartons to a Market stall.
2. **Powder:** belt the cracked eggs through a chute into an **Egg breaker** (8). Pipe its front into the
   back of an **Egg pasteurizer** (9) with a Boiler's steam on its right side (R before placing), then pipe
   on into a **Spray dryer**, click the dryer and pick *Spray-dry liquid egg*.
3. **Grit:** belt the breaker's eggshells back to the coop's chute (with its corn) and click the coop to
   pick *corn and shell grit*.

Look for: the washer's blue brush hood over a yellow candling panel with one dark cracked egg; the
breaker's ring of cracking cups and its yolk trough; the pasteurizer's yellow balance tank and the long
zigzag holding tube. **B** (search "egg") shows the routes; **L** shows rates.

## Your calls

- **"Dairy & eggs" shares a tab (9 buildings).** I went with one tab rather than a 16th tab. The tab
  button fits the longer name, but say if you'd rather have a separate Eggs tab.
- **Egg products comes after Milk powders**, because egg powder needs the spray dryer. That puts eggs
  late, even though hens come early. Alternative: put Egg products after Livestock and lock only the
  egg-powder recipe behind Milk powders. Say if you want that.
- **The washer shares its back edge** between the water pipe and the cracked-egg belt (as the scalder
  does). On a 2×2 that leaves exactly one tile for each. If that feels fiddly, I could make it 2×3 or send
  cracked eggs out a side.
- **No graded eggs contract yet.** Cartons and powder only sell at a Market stall. A town order for egg
  powder (it keeps and ships well) would give the chain a goal.
- Prices and times are first guesses.

## Still open

The unit test run still prints a "resources still in use" warning at exit. It only happens in tests,
it's harmless, and it was there before tonight. The game's smoke run is clean.
