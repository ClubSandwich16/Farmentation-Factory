# Night of 2026-12-09: the beef line

No new comments from you on the design doc. Tonight I did the next open line in the roadmap,
**"Beef line: stun and bleed, hide puller, eviscerator, chill cooler (slow), fabrication; hides and
offal off"**. It's ticked in the roadmap.

(Skipped, as before: *Tune air freight* waits for your "later", *Bad inputs* and *Transport tiers*
wait for your pick from the options in the doc, and GodotSteam waits for the Steam App ID.)

## What's new

- **Beef line research** (after Livestock; 20 beef + 60 planks + 30 bricks, or 150 RP). It unlocks
  five stations on the **Animals** tab, keys 6 to 0:

  | Station | In | Out the front | Out the back | Time |
  | --- | --- | --- | --- | --- |
  | Stun and bleed station (2×2) | fed steer | bled carcass, and 10 blood by **pipe** | — | 6 s |
  | Hide puller (2×2) | bled carcass | skinned carcass | cattle hide | 6 s |
  | Evisceration table (2×2) | skinned carcass | warm beef sides | 3 offal | 8 s |
  | Chill cooler (3×3) | warm beef sides | chilled beef sides | — | **30 s** |
  | Fabrication room (3×3) | chilled beef sides | 8 beef | 2 fat trim + 2 bone | 10 s |

- The **cooler is the bottleneck on purpose** ("slow" in the roadmap; the real chill is 24 hours).
  One stun box keeps about five coolers busy, so the ratio puzzle is: split the warm-sides belt
  over several coolers.
- One steer through the line is worth about **$142** (8 beef, hide, offal, fat, bone, blood)
  against **$90** from the packing plant. The packing plant stays as the quick, early route.
- **Blood** sells at the Liquids buyer for now ($0.20 a unit). If the stun box's front pipe goes
  nowhere, it stops with "Blood can't get out", like any machine with a fluid product.
- Fix: the **Bright ideas** achievement ("research your first technology") had been asking for
  27 technologies since the refinery nights: each time we added research, its count was raised by
  mistake along with *Know-how*. It unlocks on the first technology again.

## How to try it

On a save with Livestock (F9 / Cmd+O), press **T** and research **Beef line**, then **Tab** to **Animals**.

1. A **Cattle barn** set to *Finish a steer…* puts steers on a belt at its front.
2. Lay the stations in a row, all facing the same way (R before placing). Between each pair put a
   one-tile **belt** then a **Chute** pointing into the next station.
3. On the stun box's front edge, next to its belt, put a **pipe** to a **Liquids buyer** (Fluids tab)
   for the blood.
4. Belts on the **back** edge of the hide puller, evisceration table and fabrication room carry
   hides, offal, fat trim and bone off to a **Market stall**. Without them those stations fill up
   and stop.
5. Click a station to watch it work; **L** shows beef per minute, and **B** (search "Beef") shows
   both routes from steer to beef.

Look for: hanging carcass icons on the belts, darker with the hide on, pink when skinned; red sides
turning pale after the cooler; a brown hide and a white bone on the back belts.

## Your calls

- **Cooler speed.** 30 s per side with one side at a time. Would you rather it hold a batch
  (say 4 sides for 2 minutes)? That looks more like a cold room, but the line then waits for four.
- **Hides, offal, fat and bone just sell for now.** Rendering (next on the list after pork and
  poultry) will turn fat, bone and offal into tallow and meat and bone meal, and blood into blood meal.
  Should hides go somewhere special, like a tannery order in a town?
- **No water or power yet.** Real plants wash and acid-spray carcasses. I could add a wash-water
  pipe on the evisceration table if you want more plumbing.
- Prices and times are first guesses.

## Still open

The unit test run still prints a "resources still in use" / leaked-instances warning at exit. It
only happens in tests, it's harmless, and it was there before tonight. The game's smoke run is clean.
