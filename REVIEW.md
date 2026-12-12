# Night of 2026-12-12: rendering

No new comments from you on the design doc. Tonight I did the next open line in the roadmap,
**"Rendering: cooker and press to tallow and meat and bone meal; blood meal and feather meal"**.
It's ticked in the roadmap.

(Skipped, as before: *Tune air freight* waits for your "later", *Bad inputs* and *Transport tiers*
wait for your pick from the options in the doc, and GodotSteam waits for the Steam App ID.)

## What's new

- **Rendering research** (after Beef line; 40 offal + 40 planks + 30 bricks, or 120 RP).
- **A new Rendering tab** after Meat, since the Meat tab was full. I went with the separate tab I
  suggested last night; the tab buttons are a little narrower so all 14 fit across 1600 px.
- **Four buildings**, every one taking **steam** by pipe (from a Boiler):
  1. **Rendering cooker** (3×3, $500, key 1). Steam at the back. Two recipes, click to switch:
     *Cook offal* (4 offal → 2 greaves + 4 tallow) or *Cook fat trim and bone* (2 + 2 → 2 greaves
     + 8 tallow). Greaves go on a belt at the front; tallow goes into a pipe at the front.
  2. **Crackling press** (2×2, $300, key 2): 2 greaves → 2 **meat and bone meal** + 3 tallow.
     The hammer mill is built in, so there's no separate "cracklings" item.
  3. **Blood dryer** (2×3, $400, key 3): blood by pipe at the **back**, steam on the **right side**
     → 2 **blood meal** per 20 blood. The stun box's blood finally has somewhere better to go than
     the Liquids buyer.
  4. **Feather hydrolyzer** (2×2, $350, key 4), steam at the back: 6 feathers → 3 **feather meal**,
     or switch it to hog hair (6 → 3).
- **Tallow** is a new fluid; it sells at the Liquids buyer ($0.40 a unit). The meals sell at a Market stall.

## How to try it

On a save with Beef line (F9 / Cmd+O), press **T** and research **Rendering**, then **Tab** to **Rendering**.

1. Put a **Boiler** (Fluids tab) on water and logs; pipe its steam to the back edge of a **Rendering
   cooker** (R before placing so its notch faces where you want the greaves to go).
2. Belt the evisceration table's back output (offal) into the cooker with a **Chute**. Or click the
   cooker, pick *Cook fat trim and bone*, and feed it the fabrication room's back belt.
3. At the cooker's front: a belt and chute into a **Crackling press**, and a pipe to a **Liquids
   buyer** for the tallow. The press's front gets a belt (meal) and a pipe (more tallow).
4. **Blood dryer:** pipe the stun box's blood into its back, steam into its right side.
5. **Feather hydrolyzer:** steam at the back, the scalder's feather belt (poultry) or hair belt (hogs)
   in by chute; click it to switch between feathers and hair.

Look for: the cooker's steel drum with its agitator, pressure gauge and the yellow tallow pan with
greaves in it; the press's dripping tray and hammer mill; the blood dryer's ring duct over a dark-red
coagulation tank; the hydrolyzer's bolted lid letting off steam. **B** (search "tallow" or "meal")
shows every route; **L** shows tallow made per minute.

## Your calls

- **Prerequisite:** I hung Rendering off **Beef line**, not Poultry line, because beef alone gives
  offal, fat trim, bone and blood. The feather hydrolyzer just sits idle until you have poultry or
  hogs. Say if you'd rather it came after Poultry line, as the roadmap order suggests.
- **Hog hair makes "feather meal".** Real plants hydrolyze hair and feathers together; I didn't add a
  separate "hair meal" item. Easy to split if you want.
- **One tallow for all species.** Real rendering keeps tallow (beef), choice white grease (pork) and
  poultry fat apart. I kept one fluid for now; splitting it would need per-species cooker recipes.
- **The meals only sell for now.** The design doc says rendering feeds the feed mill (and biodiesel).
  The M13 feed mill line is the natural place to make meat and bone meal, blood meal and feather
  meal into feed ingredients, and tallow a fat source for feed or a biodiesel feedstock later.
- Prices and times are first guesses.

## Still open

The unit test run still prints a "resources still in use" warning at exit. It only happens in tests,
it's harmless, and it was there before tonight. The game's smoke run is clean.
