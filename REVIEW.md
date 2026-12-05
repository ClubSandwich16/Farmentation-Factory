# Night of 2026-12-05 — air deliveries, then more planes, cargo planes and airports

No open comments from you on the design doc. GodotSteam (M7) is still waiting on your Steam App ID.
Tonight had two parts.

1. **Contract deliveries by air** (the roadmap line): Flight research, airstrips, biplanes and
   Highmoor's airfield.
2. Then, from your reply ("there will be more than one plane, and much bigger planes, airports"):
   **several planes per base, a big cargo plane and the Airport**, plus a bigger order for it to fly.
   I left cost, speed, load and orders as they were, as you asked.

## What's new

- **Airstrip** (Flight research, $1,200, 6x2): anywhere on open land. Builds a **Biplane** from 40 planks
  + 20 fiber. A biplane carries 60 items at 20 tiles a second, in a straight line over anything.
- **Airport** (Airports research after Highmoor's order, $6,000, 12x5): a tarmac runway, an apron with
  **three stands**, a terminal and a control tower. It builds a **Cargo plane** for each stand, one at a
  time, from 100 planks + 50 fiber + 40 bricks. A cargo plane carries **200 items** at 16 tiles a second
  and has two engines.
- **Planes at one base take turns loading**: the first fills up, then the next. Each takes off on its own
  when full, after a short wait (20 s biplane, 30 s cargo plane), or with the last of the order.
- A base asks for the next plane's parts **and** cargo for its built planes at the same time, so one
  mixed belt can feed both.
- **Highmoor** (about 420 tiles inland): *Fresh bread for Highmoor*, 120 bread + 60 gluten.
- **Stonecross** (about 650 tiles inland): *Airlift to Stonecross*, 400 starch + 400 corn gluten feed,
  after Highmoor's.
- If an order closes while a plane is loaded, its cargo goes back into the base's store rather than
  being flown to the wrong town.
- **0** now picks the tenth building in a tab (Logistics has ten now).

## How to try it

You need a save that has finished *Ship's biscuit for Saltmere* (any land: planes don't need the sea).

1. **T** → research **Flight**. **C**: *Fresh bread for Highmoor* has a plane icon; its details say how
   far and which way. A toast says when Highmoor's airfield appears; **M** shows its flag.
2. Logistics → **9 Airstrip**, place it on open grass. Hover it: stand 1 says what the biplane needs.
   Feed planks and fiber; watch the frame fill in on the runway.
3. Feed bread and gluten. Follow a plane after take-off: it **grows and its shadow slides away** as it
   climbs, and comes back down to land. Build a second airstrip to fly twice as much.
4. After Highmoor: research **Airports**, then Logistics → **0 Airport** (it's big: 12x5). Feed planks,
   fiber and bricks: three blue twin-engine cargo planes appear one after another on the marked
   stands. Hover the airport to see all three stands' planes at once.
5. Feed starch and corn gluten feed for *Airlift to Stonecross* and watch the planes take turns.

## Your calls

- Later, as you said: plane costs, speeds, loads and the orders.
- **Stands:** an airstrip has 1, an airport 3. More stands, or bigger airports to come?
- **Every plane flies to the one open air order.** Giving planes their own routes or schedules
  (like trains) would be the next step for a real airline.
- **Planes are drawn above everything** (buildings, trains), shadows included.

## Still open

The unit test run still prints "23 resources still in use" at exit (test-only, harmless, there before
tonight).
