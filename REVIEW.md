# Night session — 2026-12-04 (contract deliveries by sea)

Tonight is the next part of the M8 line *"Contract deliveries by sea and air"*: the **sea** route,
a quay at Kingsport with a harbour ship, a town across the water and one new contract. Planes are
left as a new roadmap line under it.

(GodotSteam in M7 is still waiting on your Steam App ID, so I skipped past it again. No open comments
from you on the design doc.)

## 1. Contracts that ship by sea

- **Saltmere** is an island town across the bay from Kingsport. It has nothing on your map: you reach
  it by ship, 45 seconds each way.
- When its contract opens, Kingsport gets a **quay** beside its goods yard: a wooden wharf with a crane
  and a basin of water with the **harbour ship** tied up in it. A toast says so. You can't build or
  remove quays.
- You don't steer the ship. **Trains bring the cargo to Kingsport's goods yard** as before; while a
  train stands there, the yard hands the ship whatever the sea contract still needs (wheat and other
  stuff stays on the train). Then the train heads on.
- The ship holds **250 items**. It sails when the hold is full, **30 s after loading starts**, or straight
  away if it already carries everything the contract still needs. The buyer gets the cargo when the ship
  **arrives**, then it sails back. Anything a train brings while the ship is away waits on the quay and
  goes aboard when it returns.
- Crates on deck show how full it is. When it sails it slips out of the basin and a label above the
  quay says where it's bound and how long is left. Toasts tell you when it leaves and arrives.

**New contract:** *Ship's biscuit for Saltmere* — 300 flour + 150 starch, by sea. Opens after *Feed
for the cattle boats*. Pays $5,000, 200 RP, 120 corn and Faster walking. It has a **ship icon** on
the contracts map (C).

## How to try it

You need a save that has finished *Feed for the cattle boats* (the train contract to Kingsport), so
you already have rail out there.

1. Load it: Kingsport now has its quay (placed when the save loads). Press **C**: *Ship's biscuit for
   Saltmere* is open with a ship icon; its details say "By ship from Kingsport's quay to Saltmere".
2. Fly to Kingsport (M for the map) and hover the **quay** east of the goods yard: "Tied up at the quay,
   waiting for cargo" and 0 / 300 flour, 0 / 150 starch.
3. Load a train with flour and starch at home and send it to *Kingsport goods yard* as before.
4. Watch the wagons empty. Hover the quay: "Loading at the quay: sails in N s", with the hold count and
   crates on deck. After 30 s (or sooner if full) it sails; hover it again or read the label.
5. About 45 s later a toast says the ship reached Saltmere; the contract's counts go up. The ship comes
   back 45 s after that.

## Your calls

- **Who delivers to the quay.** Tonight only **trains at the goods yard** feed the ship, so a sea
  contract needs the Kingsport railway first. Should trucks (or belts from a warehouse) be able to fill
  the quay too?
- **The ship is the harbour's, not yours.** You can't build ships or set their timetable. That keeps
  it simple; owning and scheduling your own ships could be a later step if you want more to do there.
- **The sea is drawn inside the quay.** The quay carries its own basin of water and the ship fades out
  as it leaves, because the land generator has no coast near Kingsport. A real coastline would be a
  bigger terrain change. Say if you want it.
- Ship size (250), dock time (30 s), voyage (45 s each way) and the contract's amounts and pay are first
  guesses.
- **Planes** are next: I'd do an airfield in a far town with a small cargo plane, much like the ship but
  faster and with a smaller hold. Say if you'd rather planes work differently.

## Still open

The unit test run still prints the "298 ObjectDB instances leaked" and "23 resources still in use"
warnings at exit (test-only, harmless, both there before tonight).
