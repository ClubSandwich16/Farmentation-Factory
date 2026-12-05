# Night of 2026-12-05 — contract deliveries by air

No open comments from you on the design doc. GodotSteam (M7) is still waiting on your Steam App ID, so
tonight is the next roadmap line: **contract deliveries by air**. This finishes the
truck / train / sea / air set.

## What's new

- **Flight** research (T), after Shipbuilding, opens once *Ship's biscuit for Saltmere* is done. It
  unlocks the **Airstrip** (Logistics tab, $1,200, 6x2 tiles).
- An airstrip goes **anywhere on open land** — no shore, no road, no rail. It first asks for
  **40 planks and 20 fiber** (the frame and the canvas) and builds a plane in 15 s.
- Then it asks only for what the open air contract still needs. Feed it with **belts and chutes,
  inserters or by hand**.
- A plane is **small and fast**: 60 items a trip (a ship takes 250), at 20 tiles a second (a ship does
  6). It **flies straight** to the town's airfield over anything. It takes off when full, 20 s after
  loading starts, or at once if it carries the last of the order.
- **More airstrips = more planes.** They share the order and never carry more than it needs.
- **Highmoor** is a new hill town about **420 tiles inland** (away from the sea). Its **airfield**
  appears when *Fresh bread for Highmoor* opens: **120 bread + 60 gluten**, paying $8,000, 300 RP,
  150 wheat and faster hand crafting.

## How to try it

You need a save that has finished *Ship's biscuit for Saltmere* (any land — planes don't need the sea).

1. Press **T** and research **Flight**. Press **C**: *Fresh bread for Highmoor* has a little plane icon,
   and its details say how far Highmoor is and which way. A toast also says when its airfield appears.
2. Logistics tab → **Airstrip** → place it on open grass near your bakery.
3. Hover it: "Building a plane: needs Plank 0 / 40, Fiber 0 / 20". Put the planks and fiber in (click it
   and drag from your pockets, or a belt and chute). Watch the plane's frame fill in on the runway.
   A toast says when it rolls out.
4. Feed it bread and gluten. Hover for "Loading: takes off in N s". After take-off, follow it: it
   **grows a little and its shadow slides away** as it climbs, and shrinks back down to land.
5. Press **M** to find Highmoor's flag; fly the camera there (right-drag or the map) to see the airfield
   with its windsock and hut. Hover the airfield for the order's progress. A toast says when a plane
   lands and how much the buyer took.

## Your calls

- **Plane cost:** 40 planks + 20 fiber, plus the $1,200 airstrip. Fiber is the wet mill's co-product, so
  planes give it a use. Too cheap or too dear?
- **Speed vs load:** 60 items at 20 tiles/s means Highmoor's 180 items take three round trips of about
  45 s each with one airstrip. Fine, or should planes carry more and fly slower?
- **Highmoor's order:** bread and gluten, chosen because they're light, valuable goods. Different
  goods, or a bigger order?
- **One plane per airstrip** going wherever the open air contract is, same as ships. Several planes
  with schedules could come later.
- Air is now the last contract route. Next unchecked roadmap line is *Move more intermediates as slurry
  in pipes (wet-mill chain)*.

## Still open

The unit test run still prints "23 resources still in use" at exit (test-only, harmless, there before
tonight). Planes fly over buildings and trains and are drawn on top of them; their shadows too.
