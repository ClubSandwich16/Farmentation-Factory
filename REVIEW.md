# Night of 2026-12-10: the pork line

No new comments from you on the design doc. Tonight I did the next open line in the roadmap,
**"Pork line: scald and dehair, smokehouse and sausage further processing"**. It's ticked in the roadmap.

(Skipped, as before: *Tune air freight* waits for your "later", *Bad inputs* and *Transport tiers*
wait for your pick from the options in the doc, and GodotSteam waits for the Steam App ID.)

## What's new

- **Pork line research** (after Beef line; 20 pork + 40 planks + 20 bricks, or 120 RP).
- **The beef stations do hogs too.** Rather than five more look-alike buildings, the stun box,
  evisceration table, chill cooler and fabrication room each get a hog recipe. Click a station and
  pick it under *Recipe*. A fresh station still starts on beef.
- **Three new buildings:**

  | Station | In | Out the front | Out the back | Time |
  | --- | --- | --- | --- | --- |
  | Scalder-dehairer (3×3) | bled hog, and 10 **water by pipe** at the back | dehaired hog | 2 hog hair | 6 s |
  | Smokehouse (2×2) | 4 pork + 1 log (hams) or 3 pork + 1 log (bacon) | 3 smoked ham, or 4 bacon | — | 30 s / 24 s |
  | Sausage kitchen (2×2) | 2 pork + 1 fat trim + 1 casings | 5 sausage | — | 8 s |

- **The whole hog route:** stun and bleed (4 s, 4 blood) → scald and dehair (6 s) → eviscerate
  (6 s; casings and offal out the back) → chill (20 s) → cut (8 s; 4 pork, fat trim and bone).
  About **$58** a hog against $24 from the packing plant. The cooler is again the slow step: three or
  four coolers keep one hog line busy (the scalder and the evisceration table set the pace at 6 s).
- **The co-products feed each other:** the casings from hog evisceration and the fat trim from
  either line go into sausage. The logs you gather go into the smokehouse.
- **New Meat tab** (after Animals in the build menu): the packing plant and all the meat stations
  moved there. The Animals tab now holds only barns, coop and spreader, and the Meat tab has 9 of
  its 10 slots in use. The tab buttons are a little narrower so 13 tabs fit.

## How to try it

On a save with Beef line (F9 / Cmd+O), press **T** and research **Pork line**, then **Tab** to **Meat**.

1. A **Pig barn** puts market hogs on a belt at its front.
2. Lay the line facing one way (R before placing): Stun and bleed station → **Scalder-dehairer** →
   Evisceration table → Chill cooler → Fabrication room. Between each pair: a belt, then a **Chute**
   pointing into the next station.
3. **Click the stun box, evisceration table, cooler and fabrication room** and pick the hog recipe
   (*Stun and bleed a hog*, *Eviscerate a hog*, *Chill a hog carcass*, *Cut a hog into pork*).
4. Pipes: blood from the stun box's front to a **Liquids buyer**; **water** from a water pump or tank
   to the scalder's back edge.
5. Back-edge belts on the scalder (hair), evisceration table (casings, offal) and fabrication room
   (fat trim, bone). Send casings and fat trim to a **Sausage kitchen** with some pork.
6. Feed pork and logs to a **Smokehouse**; click it to choose hams or bacon.

Look for: a pale hog floating in the steaming scald tub, the paddle drum beside it; the smokehouse
chimney smoking; new icons for ham (with its bone), wavy bacon rashers, linked sausages and a coil of
casings. **B** (search "Sausage" or "Ham") shows the whole route.

## Your calls

- **Shared stations or separate ones?** I reused the beef stations with a click-to-switch recipe.
  Real plants run separate lines, and a busy player might prefer a station that takes whatever animal
  arrives. Options: keep it (simple), make the stations pick the recipe from what the chute brings,
  or give hogs their own stations.
- **Scald water is cold water.** The scalder takes plain water. It could take steam from a boiler
  instead (more plumbing, more realistic).
- **No salt or cure yet.** Real hams and bacon are brined (salt, sugar, nitrite) before smoking. A
  salt item would need a source (a salt contract or a mine). Logs stand in for the smoke wood.
- **The Meat tab will fill up.** Poultry is next and needs about four stations (scald and pick,
  eviscerate, chill, cut-up); with 9 of 10 slots used, poultry may reuse stations like the hogs did,
  or get its own tab.
- Prices and times are first guesses. Nothing buys ham, bacon or sausage except the market stall yet;
  a town order for them would make a good contract.

## Still open

The unit test run still prints a "resources still in use" / leaked-instances warning at exit. It
only happens in tests, it's harmless, and it was there before tonight. The game's smoke run is clean.
