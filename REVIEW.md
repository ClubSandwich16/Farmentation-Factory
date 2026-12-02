# Night session — 2026-12-02 (contract deliveries by truck)

Tonight is the first part of the M8 line *"Contract deliveries by different routes (truck, train,
sea, air) and more contracts and farmer upgrades"*: the **truck** route, three new contracts and a new
farmer upgrade. Trains, ships and planes are left as a new roadmap line under it.

(GodotSteam in M7 is still waiting on your Steam App ID, so I skipped past it again.)

## 1. Contracts that ship by truck, to towns on the map

Some contracts are too big to carry: the buyer is in a **town** out on the map, and only goods a
**truck** unloads at that town's **freight depot** count. (After your reply I replaced the depot you could
build yourself with towns, same evening.)

- **Millbrook** (about 45 tiles from the farm) buys flour; **Ashford** (about 100 tiles) buys starch.
  Later contracts reach farther out.
- A town **appears when one of its contracts opens**: a toast tells you how far and which way, the map
  (M) shows a yellow flag with its name, and in the world you'll see cottages around its depot.
- Build a **road** from your truck stop out to the depot, click the **truck stop**, pick e.g.
  *Millbrook depot* under *Trucks from here deliver to*, and add a truck.
- Trucks bound for a depot only load what that town's contract still needs (a mixed stop is fine).
- A truck contract fills **in the background**: work on a local contract by hand at the same time.
- On the contracts map (C), truck contracts have a **truck icon**, say which town, and how far and
  which way it is.
- You can't build or remove depots yourself. Saves with a depot from the earlier build lose it and get
  the $200 back.

**Try it:** finish First harvest → Flour → Bran for the pigs (Millbrook appears), research *Roads and
trucks* (T), press M to find Millbrook, then lay road from a truck stop near your mill to the depot. Put
flour in the stop, send its trucks to *Millbrook depot*, add a truck. Hover the depot to see what the
buyer has collected.

## 2. New contracts and a new upgrade

| Contract | After | Wants | Delivery | Pays | Upgrade |
| --- | --- | --- | --- | --- | --- |
| Seed corn for the neighbours | First harvest | 40 corn | by hand | $180, 10 RP | Bigger pockets |
| Flour by the truckload | Bran for the pigs | 120 flour | truck | $1,000, 45 RP | Bigger pockets |
| Starch for the paper mill | The first wet mill + Bran for the pigs | 100 starch | truck | $1,600, 70 RP | Faster walking |

**Bigger pockets** adds 10 inventory slots (a new row on the inventory bar). Your save keeps them.

## Your calls

- **Town distances:** Millbrook 45 tiles, Ashford 100. 100 tiles of road is a lot at $3 a tile plus
  rivers in the way; is that the right size for "medium distance", or should Ashford wait for trains?
- Towns are just a depot and some cottages for now. Should they grow, have a market, or offer their own
  contracts board when you arrive?
- All the numbers (amounts, pay, which contract gives which upgrade) are first guesses.
- Other farmer upgrades you mentioned (a cart, a bike): a cart could be "bigger pockets, but only while
  walking on roads". Tell me if you want it.

## Still open

The unit test run still prints the "298 ObjectDB instances leaked" warning (test-only, harmless).
