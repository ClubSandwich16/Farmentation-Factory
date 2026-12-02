# Night session — 2026-12-02 (contract deliveries by truck)

Tonight is the first part of the M8 line *"Contract deliveries by different routes (truck, train,
sea, air) and more contracts and farmer upgrades"*: the **truck** route, three new contracts and a new
farmer upgrade. Trains, ships and planes are left as a new roadmap line under it.

(GodotSteam in M7 is still waiting on your Steam App ID, so I skipped past it again.)

## 1. Contracts that ship by truck

Some contracts are now too big to carry: the buyer collects at a **Freight depot**, and only goods a
**truck** unloads there count.

- **Freight depot**: Logistics tab, $200, unlocked with the *Roads and trucks* research. A blue yard
  with crates and a yellow flag. Put it on a road.
- Click one of your **truck stops** and pick the depot under *Trucks from here deliver to*.
- Trucks bound for a depot only load what the contract still needs, so a mixed stop is fine: the rest
  stays put (and anything the buyer doesn't want goes back into the stop).
- A truck contract fills **in the background**: you can work on a local contract by hand at the same time.
- On the contracts map (C), truck contracts have a **truck icon** and a *Delivery:* line; the "Hand over"
  button is replaced by a hint.

**Try it:** finish First harvest → Flour → Bran for the pigs, research *Roads and trucks* (T), then:
truck stop → road → freight depot. Put flour in the truck stop (drag from your inventory), click the stop,
send its trucks to the depot, add a truck. Hover the depot to see how much the buyer has collected.

## 2. New contracts and a new upgrade

| Contract | After | Wants | Delivery | Pays | Upgrade |
| --- | --- | --- | --- | --- | --- |
| Seed corn for the neighbours | First harvest | 40 corn | by hand | $180, 10 RP | Bigger pockets |
| Flour by the truckload | Bran for the pigs | 120 flour | truck | $1,000, 45 RP | Bigger pockets |
| Starch for the paper mill | The first wet mill + Bran for the pigs | 100 starch | truck | $1,600, 70 RP | Faster walking |

**Bigger pockets** adds 10 inventory slots (a new row on the inventory bar). Your save keeps them.

## Your calls

- **Where is the buyer?** Right now you build the depot wherever you like, so a truck route can be
  two tiles long. Should depots be fixed places on the map (a town at the edge of your land you must
  build a road to)? That would make the "trucks for medium distance" tier really mean distance.
  Same idea later for a rail station in town, a harbour, an airstrip.
- All the numbers (amounts, pay, which contract gives which upgrade) are first guesses.
- Other farmer upgrades you mentioned (a cart, a bike): a cart could be "bigger pockets, but only while
  walking on roads". Tell me if you want it.

## Still open

The unit test run still prints the "298 ObjectDB instances leaked" warning (test-only, harmless).
