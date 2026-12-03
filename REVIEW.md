# Night session — 2026-12-03 (contract deliveries by train)

Tonight is the next part of the M8 line *"Contract deliveries by train, sea and air"*: the **train**
route, a new far town with a goods yard, and one new contract. Ships and planes are left as a new
roadmap line under it.

(GodotSteam in M7 is still waiting on your Steam App ID, so I skipped past it again. No open comments
from you on the design doc.)

## 1. Contracts that ship by train, to a town's goods yard

- **Kingsport** is a harbour town about **170 tiles** from the farm. It appears when its contract opens
  (after *Nothing goes to waste*, the same contract that opens Railways research). A toast says how far
  and which way; the map (M) shows its flag.
- Instead of a freight depot it has a **goods yard**: a goods shed with a **loop of track round it**.
  Trains can't reverse, so the loop is how a train comes in, stops and heads back out. You lay rail from
  your farm and join it to any side of the loop.
- Put the yard in a train's schedule like any station ("Kingsport goods yard" in *Add station…*). While
  the train stands there, the buyer **takes what the contract still needs** out of the wagons (about 20
  items a second) and leaves anything else on board. Then the train **heads on by itself**: its schedule
  line says *Leaves when unloaded* instead of a wait rule.
- The contract fills **in the background**, like truck contracts. On the contracts map (C), train
  contracts have a small **wagon icon**.
- You can't build or remove goods yards yourself.

**New contract:** *Feed for the cattle boats* — 200 gluten feed + 100 starch, by train to Kingsport.
Pays $3,000, 120 RP, 80 corn and Longer reach.

## How to try it

It's late in the tree, so the quickest way is a save that has finished *Nothing goes to waste*:

1. Press **C** and check *Feed for the cattle boats* is open (wagon icon). Its details say how far and
   which way Kingsport is; press **M** to find the flag.
2. Fly there (drag the map) and hover the goods yard: the card shows the buyer and 0 / 200, 0 / 100.
3. Lay rail from a station near your wet mill out to the loop (it's a long line: about $6 a tile).
   Put a Locomotive and a Cargo wagon or two on it.
4. Load the wagons with gluten feed and starch using inserters at your home station.
5. Click the train: add your home station (*until full*) and *Kingsport goods yard*, then **Go**. Watch
   the counts on the yard's hover card go up, and the train leave once the buyer has taken what it wants.

## Your calls

- **Distance:** Kingsport is 170 tiles out: about $1,000 of rail. Too far, or about right for "long"?
- **Loading needs inserters** (Mechanical arms research). That fits "inserters come late", but it
  means the first train contract needs that research too. Should chutes be able to load a wagon?
- Kingsport is a **harbour** on purpose: it's where I'd put the sea route (a ship from Kingsport to a
  farther buyer) when we get to ships. Say if you'd rather the sea route work differently.
- The yard comes with its loop of track already laid, so trains can always turn there. If you'd rather
  the player lays that loop too, it's a one-line change.
- Amounts and pay are first guesses again.

## Still open

The unit test run still prints the "298 ObjectDB instances leaked" warning (test-only, harmless).
