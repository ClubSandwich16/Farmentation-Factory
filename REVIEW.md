# Night of 2026-12-11: the poultry line

No new comments from you on the design doc. Tonight I did the next open line in the roadmap,
**"Poultry line: scald and pick (feathers), eviscerate, chill, cut-up"**. It's ticked in the roadmap.

(Skipped, as before: *Tune air freight* waits for your "later", *Bad inputs* and *Transport tiers*
wait for your pick from the options in the doc, and GodotSteam waits for the Steam App ID.)

## What's new

- **Poultry line research** (after Pork line, since it uses the scalder; 40 chicken + 40 planks +
  20 bricks, or 100 RP).
- **The red-meat stations do broilers too**, the same click-to-switch way as hogs: the stun box,
  the scalder-dehairer (it picks feathers instead of dehairing), the evisceration table and the
  fabrication room each get a broiler recipe. Beef (and hog, on the scalder) stay the defaults.
- **One new building, the Immersion chiller** (2×3, $350): a long ice-water trough with an auger,
  the way real poultry plants chill birds. It takes **water by pipe at the back** (5 a bird) and
  chills a bird in 10 s, so it doesn't clog the slow chill cooler the beef and hog lines use.
- **The route:** stun and bleed (3 s, 2 blood) → scald and pick (4 s, 6 water, 2 feathers out the
  back) → eviscerate (4 s, giblets and offal out the back) → chill (10 s) → cut up (6 s).
- **Cut-up:** 2 **chicken breast** out the front; 2 **chicken legs**, 2 **chicken wings** and
  1 **chicken frames** out the back.
- **Chicken franks:** the sausage kitchen's new recipe turns 4 frames + 1 casings (from the hog line)
  into 4 franks.
- About **$25** a crate down the line against $18 from the packing plant.

## How to try it

On a save with Pork line (F9 / Cmd+O), press **T** and research **Poultry line**, then **Tab** to **Meat**.

1. A **Chicken coop** set to *Raise broilers on corn and soybean meal* (click it) puts crates of broilers on a belt at its front.
2. Lay the line facing one way (R before placing): Stun and bleed station → Scalder-dehairer →
   Evisceration table → **Immersion chiller** (key 0) → Fabrication room. Between each pair: a belt,
   then a **Chute** pointing into the next station.
3. **Click the stun box, scalder, evisceration table and fabrication room** and pick the broiler
   recipe (*Stun and bleed broilers*, *Scald and pick broilers*, *Eviscerate broilers*, *Cut up
   broilers*). The chiller has only one recipe.
4. Pipes: blood from the stun box's front to a **Liquids buyer**; **water** to the back edge of both
   the scalder and the chiller.
5. Back-edge belts on the scalder (feathers), evisceration table (giblets, offal) and fabrication
   room (legs, wings, frames). Frames plus casings into a **Sausage kitchen** set to *Make chicken
   franks*.

Look for: the chiller's blue trough with birds riding the auger flights and ice chips floating;
new icons for a dressed bird (white once chilled), a feather, a bent chicken wing and a breast
fillet. **B** (search "Chicken breast" or "franks") shows the whole route.

## Your calls

- **The Meat tab is full** (10 of 10). Rendering is the next roadmap line (cooker, press, blood meal,
  feather meal) and needs new buildings. Options: a new **Rendering** tab (it's really a separate
  plant), or let tabs scroll past 10. I'd go with a Rendering tab.
- **Legs, wings and frames share the back belt.** The fabrication room has only front and back, so
  three co-products leave together. Fine for a market stall; awkward if you want wings alone for an
  order. A filter splitter (or a sorting inserter) would fix it — want one on the roadmap?
- **Chiller water is plain water**, used up like the scalder's. Real chillers recycle chilled water
  and need refrigeration; we could add an ice or chilled-water step later.
- Prices and times are first guesses. Nothing buys breasts, wings or franks except the market stall;
  a town order for chicken parts and franks would make a good contract.

## Still open

The unit test run still prints a "resources still in use" warning at exit. It only happens in tests,
it's harmless, and it was there before tonight. The game's smoke run is clean.
