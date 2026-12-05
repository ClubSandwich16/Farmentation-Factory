# Session — 2026-12-04 (shipyards, and a natural sea, streams, lakes and rivers)

Blake, after tonight's harbour ship: *"Ships should get filled through a shipyard. There should also be
seas and lakes and rivers and streams and all of that"* (and: all of them, very natural; ships sail on
real water). This replaces the harbour ship I built earlier tonight.

## 1. A sea, streams, bigger lakes and rivers (new games only)

- Every new world has a **sea** about 170 tiles from the start, in a direction set by the seed. The
  coastline is wavy, with **bays, headlands, beaches** and **islands** offshore, and the land slopes
  gently down to it.
- **Rivers** are wider and longer and open into **estuaries** where they meet the sea.
- **Streams** — thin creeks one or two tiles wide — wind through the wetter country and run into the
  rivers and lakes. You can **wade across streams**, so they don't wall you in. Ships can't use them.
- **Lakes** are bigger.
- The start is always dry ground; rivers now thin out before they get there.

**Old saves keep their old land** (no sea). I did that on purpose so nothing ends up under water.
To see the new land and to ship by sea, start a **new game**.

## 2. Shipyards and ships on real water

- New research **Shipbuilding** (after *Feed for the cattle boats*) unlocks the **Shipyard**
  (Logistics tab, $800, 3x3).
- Build it on a shore with its **front facing water** (press **R** to turn it; the little notch shows
  the front). The water must be sea, a river or a lake — a ship has to be able to float there.
- The shipyard first asks for **60 planks** and **builds its ship** on its slipway (about 20 s once the
  planks are in). You can watch the hull go from ribs to a finished hull.
- Then it asks only for what the open sea contract still needs. Fill it with **belts and chutes,
  inserters (e.g. from a train), or by hand**.
- The ship loads up to **250 items** and sails when full, **30 s after loading starts**, or straight
  away if it carries everything still needed. It **finds its own way over the water** to the town's
  quay and sails there (6 tiles/s). The buyer takes the cargo when it arrives, then the ship sails home.
- **Saltmere** is now a town on the coast with a **quay** facing the sea (round the coast from you,
  about 260 tiles out). *Ship's biscuit for Saltmere* (300 flour + 150 starch) is delivered there.
- A shipyard on a lake that doesn't join the sea says "No way over water" in its card.

## How to try it

1. **Start a new game.** Press **M**: the sea is on the map, with islands. Fly along the coast to see
   beaches and estuaries; look for thin blue streams inland and walk across one.
2. To ship something without playing to the late game, you'll need a save that has finished *Feed for
   the cattle boats* **on new land**. Old saves have no sea.
3. Research **Shipbuilding** (T). Press **C**: *Ship's biscuit for Saltmere* has a ship icon, and its
   details say how far Saltmere is and which way. **M** shows Saltmere's flag on the coast.
4. Pick **Shipyard** in the Logistics tab. Place it on the coast with **R** turning its front to the
   sea (the ghost goes red if it isn't facing usable water). Hover it: "Building a ship: needs planks".
5. Put 60 planks in (by hand or by belt). Watch the hull build, then the ship tie up alongside.
6. Feed it flour and starch. Hover it for "Loading: sails in N s". It sails off along the coast;
   follow it. A toast says when it reaches Saltmere and the contract counts go up.

## Your calls

- **Old saves have no sea.** Converting an old world would flood buildings near new rivers and lakes.
  If you'd rather old saves get the new land anyway (with anything under water refunded), say so.
- **Planks only** to build a ship (60). Should a ship cost more (bricks, money) or be a building you
  pay for?
- **One ship per shipyard**, going wherever the open sea contract is. Owning several ships and giving
  them schedules, like trains, could come later.
- **Ships can use rivers and lakes too**, so a shipyard up a river that reaches the sea works. Is that
  what you want, or sea only?
- The coast is about 170 tiles from the start in a direction set by the seed. Closer or farther?
- **Coast and stream amounts are tuned by eye.** Tell me if there are too many lakes or streams, or too
  few, for your liking.
- Air deliveries are still the next roadmap line.

## Still open

The unit test run still prints the "298 ObjectDB instances leaked" and "23 resources still in use"
warnings at exit (test-only, harmless, both there before tonight). The first time a ship sails, it
works out its route (about 0.1 s for a 330-tile trip), which may show as a tiny hitch.
