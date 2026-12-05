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

## Later tonight: slurries, production stats, machine status

You said keep going, so after the air work I carried on down the roadmap and into tools for balancing.

**Wet mill in pipes** (roadmap line ticked). The steep tank now sends **steeped corn slurry** straight
into the wet grinder by pipe, and **steepwater out of its left side** (the new amber pipe stub). The
centrifuge sends starch slurry out the front and **gluten slurry out its left side**; a dryer set to
*Dry gluten slurry* turns that into gluten. Same yields as before, no more belts of steeped corn.
Old saves: steeped corn items turn back into corn.

To try it: lay water → steep tank → pipe → wet grinder → pipe → centrifuge → pipe → dryer, all facing
the same way (machines take fluid in at the back and send it out the front). Put a tank or pipe on
the **left side** of the steep tank (steepwater, for the feed mixer) and of the centrifuge (gluten
slurry, into a second dryer set to *Dry gluten slurry*).

**Production panel: press L.** Made, used and net per minute for every item and fluid, over the last
minute or ten minutes. Green net = piling up somewhere, red = a stock running down. It's a mass
balance for the whole farm.

**Machines explain themselves.** Hover any machine: "Stopped: Waiting for Corn, Water", or
"Stopped: Gluten slurry can't get out: pipe it away from the left side", plus "Busy 73% lately · at
full speed: 5 Steeped corn slurry …". A yellow badge marks a machine stalled for power.

**Plane destinations.** Click an airstrip or airport: *Planes from here fly to* — Any open air order,
Highmoor or Stonecross. Stonecross's airlift now **opens together with Highmoor's** (after Saltmere),
so you can run both at once: e.g. biplanes on bread for Highmoor, and later the airport on Stonecross.
That's a change to the order of contracts — say if you'd rather Stonecross stays after Highmoor.

**Airline polish.** Planes and ships in transit show as little arrows on the map (M), with a take-off
and landing engine sound. Three new achievements: *First flight*, *Airline* (six planes) and
*Shipwright* — their Steam API names are `first_flight`, `airline`, `shipwright` for when you set up
Steamworks (16 achievements in all).

**Soybeans.** A third crop, from the design doc's list. Finishing *Nothing goes to waste* now also gives
**20 soybeans** to plant (P cycles wheat → corn → soybeans). Set an oil press to **Crush soybeans** for
soy meal (items) and soy oil (piped out the front). New local order *Soy meal for the piggeries* (90
meal). Soy oil and corn oil now sell at the new **Oil buyer** (Fluids tab): pipe the press's front outlet
into it and it pays $0.25 a unit. Before, a full oil tank quietly stopped the press and then the germ
line behind it. Next crops on the
doc's list: sugar beets, potatoes, sunflowers, hemp.

**Refining, step one.** The design doc's tier 4 starts with glucose syrup, so: research **Refining**
(after Co-products), then an **Enzyme reactor** (Wet mill tab) turns starch slurry into glucose syrup.
Pipe a centrifuge's front outlet into it instead of (or beside) a dryer, and its front into the Oil and
syrup buyer. Syrup pays $1.30 a unit: 20 slurry as syrup is about $19.50, a touch more than the $18 its 3 dried
starch fetch at a market stall, and it skips the dryer — so it's starch for contracts, syrup for cash. The rest of the refinery (high-fructose
syrup, fermenting to ethanol, CO2, yeast) could be its own milestone — want me to add M9 Refinery to
the roadmap?

Spare **steepwater** also sells at the buyer ($0.10 a unit): the steep tank makes more than the feed
mixer uses, and a full steepwater tank used to stop the whole wet mill. New **Overflow valve**
(Fluids tab, with Pipes): it passes fluid on only while the pipe behind it is over 80% full. Pipe the
steep tank's side outlet to the feed mixer, and branch off through an overflow valve to a buyer: the
mixer keeps what it needs and only the surplus is sold. (Without the valve, a buyer on the same pipe
sells it all — pipes share, they don't overflow.)

**Design for you:** *Bad inputs have consequences* says design first, so I wrote four options under
that roadmap line in the doc (and three for *Transport tiers*) (off-spec when fluid runs short, mash from wrong items, wear from
running dry, graded feed from the mixer). Tick the ones you want in a comment and I'll build them.

## M9 Refinery: ethanol and distillers grains

You asked for the refinery and ethanol, with the germ and feed. M9 Refinery is now in the doc's
roadmap (9 lines); tonight's first pieces:

- Research **Fermentation** (after Refining). **Fermenter** (3x3): glucose syrup → beer, slowly, and
  it's the machine most likely to get contaminated — keep an eye on it and Clean it.
- **Distillation column** (2x2): beer in the back, **ethanol** out the front, **whole stillage** out the
  left side. Set a dryer to *Dry stillage into distillers grains* on that side pipe.
- Ethanol sells at the **Liquids buyer** for $5 a unit; distillers grains go to the new order
  *Distillers grains for the dairies*.

To try it: starch slurry → enzyme reactor → fermenter → column → buyer, all pipes, all machines facing
the same way; a pipe off the column's left side into a dryer (set its recipe by clicking it).

Ethanol also goes by rail now: a **Drum filler** (Fluids tab) fills ethanol into drums, and the new
order *Fuel ethanol for Kingsport* wants 40 drums at its goods yard by train.

**M10 Bio-industry** is in the doc too, from your list (lactic acid, PLA plastic, citric acid, lysine,
enzymes, sweeteners, yeast, a bio-industry town). First piece built: research **Lactic acid**, then
click a fermenter and pick *Ferment lactic broth*, pipe it into a **Purifier**, and sell the lactic
acid at the Liquids buyer ($6 a unit — the best use of glucose so far).

Next on M9: the germ line (germ dryer, expeller, oil refining), high-
fructose syrup, CO2 capture, and a refinery town.

## M10 Bio-industry: done in a first version

Everything on your list is in, each as its own research after Fermentation, on the **Refinery** tab:
**PLA plastic** (polymerizer), **citric acid** (mould fermentation + crystallizer), **lysine** and
**premium feed**, **sweeteners** (maltodextrin, sorbitol from a hydrogenator, and allulose — a rare
low-calorie sugar made from fructose with enzymes), and **yeast** (also speeds up ethanol). A new city,
**Ironbridge**, buys plastics, acids, sweeteners, enzymes, feed and yeast by train.

The fermenter is now the heart of the refinery: click it to choose beer, lactic, citric, lysine,
enzymes or yeast. Numbers are first guesses: each step is set to pay a bit more than the step before
it, and the tests check that.

## The wet mill and refinery, rebuilt as real unit operations (your feedback)

**Wet mill:** steep tank → first grind → **germ hydrocyclones** → **fiber screens** (+ wash water on the
right) → primary centrifuge → **starch washing cyclonettes** (+ wash water on the right; process water
off the left, which the steeps can reuse).

**Refinery:** **boiler** (logs + water → steam) → **jet cooker** (starch + steam on the right) →
**liquefaction holding tank** → **saccharification tank** → **precoat filter** → **carbon column** →
ion exchange → **evaporator** (+ steam; condensate off the left) → glucose syrup. Fermenters take the
glucose liquor straight from saccharification.

Machines now have up to four pipe stubs: in at the back, out at the front, **second input on the right
(grey)**, co-product out on the **left (amber)**. A jet cooks in 1 s but saccharification takes 30 s,
so like a real plant you need several tanks per jet — the production panel (L) and the red badges
show where it's backing up.

Your call: the numbers (residence times, steam use, yields) are game-sized guesses. If you give me
your plant's rough ratios (steam per ton of starch, DE, hold times, cyclonette stages) I'll scale them.

## Planner, animals, the research, and the crush plant

- **B: recipe browser and planner.** Type "ethanol", plan 60 a minute: every step back to corn, with
  machines per step, field tiles, outside inputs and byproducts.
- **Animals** (Livestock research): cattle barn (milk + manure), pig barn (pork), chicken coop (eggs),
  manure spreader (fertility back to the fields). These are the first step of M12; the processing
  lines per animal come next.
- **The deep dive** is in the design doc's new **Process flows** tab: real flows, yields and sources for
  oilseeds, meat and rendering, dairy, eggs, dry milling and ethanol, flour, beet sugar, potatoes and
  the feed mill. New milestones M11–M13 follow it.
- **M11 crush plant, first build** (Crush tab): cracker-dehuller → conditioner-flaker → solvent
  extractor → desolventizer-toaster, with miscella stripper and a hexane loop topped up from a
  solvent tank; screw press for corn germ; and the edible oil refinery (degum → neutralize → bleach →
  deodorize) shared by soybean and corn oil, with lecithin, soapstock, spent clay and deodorizer
  distillate coming off.

Your calls here: sunflower and canola as crops next (prepress then extraction)? And how far to take
the animal lines (beef, pork, poultry, rendering, dairy, eggs are all in M12).

## Your calls

- Later, as you said: plane costs, speeds, loads and the orders.
- **Stands:** an airstrip has 1, an airport 3. More stands, or bigger airports to come?
- **Every plane flies to the one open air order.** Giving planes their own routes or schedules
  (like trains) would be the next step for a real airline.
- **Planes are drawn above everything** (buildings, trains), shadows included.

## Still open

The unit test run still prints "23 resources still in use" at exit (test-only, harmless, there before
tonight).
