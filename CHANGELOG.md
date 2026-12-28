# Changelog

## 2026-12-28

- **Blueprints: copy a group of buildings and build it again.** Every open roadmap line still waits on
  Blake, so tonight is another tool that changes no rules, the next step after last night's copy and
  paste: a working line can now be repeated in one click instead of building it piece by piece.
  - **Ctrl+C** (Cmd+C on a Mac) with nothing in hand, then **drag** over the buildings. Everything the box
    touches is copied (outlined in blue as you drag) with its facing and setting (recipe, source item,
    crop, plane town, truck destination). Contents, fields and trains are not copied.
  - You now hold the group as a ghost centred on the cursor: green where a building fits and the money
    lasts, red where not. **Click** to build it (it stays in hand for more copies), **R / Shift+R** to turn
    it a quarter turn, **Q / Esc** to put it away, **Ctrl/Cmd+V** to pick the last one up again.
  - It builds through the normal placement rules and prices, and builds what it can: the toast says e.g.
    *Built 9 of 12 ($830) · 2 in the way, 1 not paid for*.
  - A truck stop that sends trucks to another stop in the same group: the copy sends to the copy. A stop
    outside the group stays the destination.
- New `Blueprint` in `src/sim/` (capture, rotated, fits, place, describe). Not saved, so no save-format
  change.
- 710 tests (13 new).

## 2026-12-27

- **Copy and paste for buildings.** Every open roadmap line still waits on Blake, so tonight is another
  tool that changes no rules: setting up twenty fermenters meant twenty panel clicks.
  - **Pipette:** with nothing in hand, press **Q** over a building to pick up the same building, facing
    and setting (recipe, source item, crop, plane town or truck destination). The menu jumps to its tab
    and the hint shows the setting, e.g. *Grinder (Mill corn)*. Every one you place gets it.
  - **Copy settings:** **Shift+right-click** a building (a toast says what was copied).
    **Paste:** **Shift+left-click**, or drag over a row of them. Holding Shift rings the building under
    the cursor green where the setting fits and red where it doesn't.
  - Recipes paste onto any machine that can run them (a hand mill's *Mill corn* onto a grinder), only
    once researched. Trucks are never sent to their own stop.
  - Pasting a new recipe works exactly like picking it in the panel: a craft under way is lost and
    unneeded ingredients move to the output.
- New `BuildingSettings` in `src/sim/` (copy, can_paste, paste, describe). No save-format change.
- 697 tests (9 new).

## 2026-12-26

- **Stopped-machines list (X).** Every open roadmap line still waits on Blake, so tonight is a tool that
  changes no rules: in a big factory it was hard to find the one fryer that ran out of oil.
  - Press **X** (or click the new **⚠ N stopped (X)** button under Settings, shown only while something is
    stopped) for a list of every machine that has stood still for 3 s or more, grouped by building and
    reason: e.g. *2× Grinder · Starved — Waiting for Wheat*, *Grinder · Backed up — Output full: Flour is
    backing up*.
  - Most urgent first: contaminated, then no power (hand mills nobody cranks), then backed up, then
    starved; bigger groups first within each.
  - **Show** moves the camera to the next machine of that group and rings it in yellow for 3 s. Walking
    snaps the camera back to the farmer.
- New `MachineReport` in `src/sim/`; `MachineSystem.idle_kind()` (an `Idle` enum beside `idle_reason()`)
  and a per-machine idle timer (`MachineState.idle_ticks`, not saved, so no save-format change).
- 688 tests (6 new).

## 2026-12-25

- **Tune air freight** (M8). Blake left the tuning "for later" on Dec 5; every other open line waits on
  his pick, so it's tonight's task. Data only, each change one line to undo:
  - **Speeds:** biplane 20 → 14 tiles/s, cargo plane 16 → 20 tiles/s. The airport's plane is now faster
    as well as bigger. Both are still 2–3x a train (7) or a ship (6).
  - **Two new air orders**, open once *Fresh bread for Highmoor* and *Airlift to Stonecross* are both done,
    so planes have work in the late game:
    | Order | Town | Wants | Pays |
    | --- | --- | --- | --- |
    | **Cold chain to Highmoor** | Highmoor | 200 frozen fries, 80 cheese, 60 butter | $32,000, 800 RP |
    | **Express to Stonecross** | Stonecross | 60 enzymes, 150 yeast, 80 whey protein, 60 egg powder | $34,000, 850 RP |
    Both pay about 7x the goods' market value, like the late rail orders (Ironbridge, Brightwater).
  - Unchanged: plane build costs, airstrip ($1,200) and airport ($6,000) prices, research costs, wait
    times, and the first two orders' rewards (see REVIEW.md).
- **Air freight numbers** you can see: hovering an airstrip or airport shows the distance, flight time
  each way and there and back, items a minute flat out, and how many flights and how long the rest of
  its order needs. The contracts map (C) shows "14 biplane flights or 4 cargo-plane flights" for air orders.
- New `AirFreight` in `src/sim/` (trip times, pace, flights, waves), with tests that pin the tuning
  targets: the cargo plane beats the biplane on speed and load, planes outrun every other route, an airport
  moves over 5x what an airstrip does, every air order fits two airport waves, late air orders pay like
  late rail orders.
- *Pillar of the village* (finish every contract) now counts 25 contracts.
- 682 tests.

## 2026-12-24

- **Market prices in the recipe browser (B) and on machine cards.** No roadmap line was free tonight
  (every open one waits on Blake), so this is a tool for balancing and for players:
  - Under each item's name: *Sells for $4 each at a Market stall* (or *a unit at a Liquids buyer*, or
    *Nobody buys it*, or what a supply tank charges).
  - After every recipe under *Made by* and *Used by*: the money it adds per craft, e.g. *(+$8 a craft)*.
  - Under every plan: *At market prices, a minute: inputs $95 → $240 product + $45 by-products = +$190 added*.
  - Hovering a machine adds *At market prices: +$6.20 a craft, +$93 a minute flat out*.
  - Ingredients are priced at what they would sell for (else what a supply tank charges); water, steam
    and other unsold streams count as free. Contracts usually pay more than market prices.
- New `MarketPrices` in `src/sim/`, with a `losing_recipes()` report: 14 recipes sell for less than
  their ingredients (worst: grinding corn grits into flour, −$10 a craft; breaking whole eggs, −$9.80).
  No prices changed; the list is in REVIEW.md.
- Removed two orphaned `.uid` files from `tools/`.
- 667 tests.

## 2026-12-23

- **Potato fries** (M13, second part of the potato line), a new research after Potatoes (60 potato strips
  + 40 planks + 40 bricks, or 120 RP). Three new buildings on the **Potatoes** tab (keys 4 to 6):
  | Building | Size, price | Recipe | Time |
  | --- | --- | --- | --- |
  | **Blancher** | 2×3, $350 | 8 potato strips + 4 steam (back pipe) → 8 **blanched strips** (front belt) | 3 s |
  | **Fryer** | 2×3, $500 | 8 blanched strips + 2 refined vegetable oil (back pipe) → 8 **par-fried fries**; or 3 beef tallow instead of the oil (click to pick) | 4 s |
  | **Spiral freezer** | 3×3, $600 | 8 par-fried fries → 8 **frozen fries**; or with 2 liquid CO2 (back pipe) in 3 s (click to pick) | 10 s |
- The fryer links the potato line to the oil refinery (RBD oil) or to rendering (tallow); the quick freeze
  uses the CO2 compressor's liquid CO2.
- Three new items: blanched strips $2, par-fried fries $3, frozen fries $4 (a new icon: a frosty bag with
  fries in a window). 8 strips ($16) become 8 frozen fries ($32) for 2 oil ($1.80) and a little steam.
- Drawings: a long steam tunnel with a mesh belt and steam puffs; a fry kettle of golden oil with paddle
  bars, bubbles and an exhaust stack; a white insulated box with a belt spiralling round a drum.
- *Know-how* now needs 43 technologies.
- 657 tests.

## 2026-12-22

- **Potatoes** (M13, first part of the potato line), a new research after Refining (50 flour + 50 planks
  + 30 bricks, or 100 RP; comes with 20 potatoes to plant).
- **Potatoes are a seventh crop** (P to pick): 7 a tile at 50% fertility (corn gives 3), 100 s to ripen
  (corn 90 s), like moist soil, fastest in spring, dormant in winter. Drawn as a bushy mound of leaves
  with small white flowers before harvest and a tuber peeking out when ripe. New potato icon.
- A new **Potatoes** tab (after Sugar) with three buildings (keys 1 to 3):
  | Building | Size, price | Recipe | Time |
  | --- | --- | --- | --- |
  | **Steam peeler** | 2×2, $400 | 10 potatoes + 4 steam (back pipe) → 8 **peeled potatoes** (front belt) + 2 **potato peel** (back belt) | 3 s |
  | **Strip cutter** | 2×2, $300 | 8 peeled potatoes + 8 water (back pipe) → 8 **potato strips** (front belt) + 8 **cutting water** (front pipe) | 2 s |
  | **Starch cyclone** | 2×2, $350 | 16 cutting water → 1 **potato starch** (front belt) + 14 water (front pipe) | 2 s |
- The cyclone's water can be piped back to the cutter, so a cutter needs only about 1 fresh water per 8 strips.
  One cyclone keeps up with two cutters.
- The **Pig barn** learns *Raise a hog on corn and potato peel* (4 corn + 8 peel + 10 water → 1 hog + 2 manure, 30 s).
- Strips sell at a Market stall ($2) until the blancher, fryer and freezer arrive. 10 potatoes now make
  8 strips, 2 peel and half a starch (about $20.50), against $10 selling the potatoes.
- Five new items (potatoes $1, peeled potatoes $1, potato peel $1, potato strips $2 with a new strips icon,
  potato starch $5) and one fluid (cutting water). Drawings: a round pressure vessel with clamp lugs, a
  gauge and a steam puff; a water tank feeding a square knife grid with strips fanning out; three small
  hydrocyclone cones on a manifold with a tray of white starch.
- **Fix:** the production planner (B) treats water as a raw input even though the starch cyclone gives
  some back.
- The building tab bar now has 18 tabs; it still fits a 1600 px window.
- *Know-how* now needs 42 technologies.
- 645 tests.

## 2026-12-21

- **Beet sugar** (M13, second part of the beet sugar line), a new research after Sugar beets (60 dried
  beet pulp + 40 planks + 40 bricks, or 140 RP). Five new buildings on the **Sugar** tab (keys 5 to 9):
  | Building | Size, price | Recipe | Time |
  | --- | --- | --- | --- |
  | **Lime kiln** | 2×3, $400 | 4 stone + 1 log → 2 **quicklime** (front belt) + 6 CO2 (front pipe; vents if not piped) | 5 s |
  | **Carbonation tank** | 2×3, $500 | 20 raw juice (back) + 6 CO2 (right side) + 2 quicklime → 20 **thin juice** (front pipe) + 2 **lime cake** (front belt) | 3 s |
  | **Juice evaporator** | 2×3, $500 | 20 thin juice + 8 steam (right side) → 8 **thick juice** (front) + 12 water (left side) | 3 s |
  | **Vacuum pan** | 2×2, $600 | 8 thick juice + 4 steam (right side) → 8 **massecuite** | 5 s |
  | **Sugar centrifugal** | 2×2, $450 | 8 massecuite → 4 **white sugar** (front belt) + 3 **molasses** (front pipe) | 2 s |
- One kiln burn makes exactly the lime and CO2 for one carbonation.
- The **Fermenter** learns *Ferment molasses* (20 molasses → 20 beer + 10 CO2, 16 s).
- 10 beets (with press water recycled) now make about 3.6 white sugar, 2.7 molasses and 2 dried pulp
  (about $25), against $11.40 selling the raw juice and $10 selling the beets.
- Three new items (quicklime $2, lime cake $1, white sugar $5, with a new sugar-cube icon) and four
  fluids (thin juice, thick juice, massecuite, molasses $0.40 at the Liquids buyer). Drawings for the
  lime kiln (stone shaft with a glowing burning zone and a charging hopper), carbonation tank (two
  tanks, muddy to clear, with CO2 bubbles), vacuum pan (domed pan of golden massecuite with crystals
  and a sight glass) and sugar centrifugal (perforated basket with a white sugar wall); the juice
  evaporator reuses the evaporator drawing.
- **Fix:** the Evaporator drawing now turns with the building (its three effects stayed upright when it
  faced east or west).
- *Know-how* now needs 41 technologies.
- 633 tests.

## 2026-12-20

- **Sugar beets** (M13, first part of the beet sugar line), a new research after Refining (60 flour +
  40 planks + 30 bricks, or 100 RP; comes with 20 sugar beets to plant).
- **Sugar beets are a sixth crop** (P to pick): 6 beets a tile at 50% fertility (corn gives 4), 110 s to
  ripen (corn 90 s), best in moist soil, fastest in summer, dormant in winter. Drawn as a low rosette of
  broad leaves; the pale shoulder of the root shows when ripe. New beet icon.
- A new **Sugar** tab (after Mills) with four buildings (keys 1 to 4):
  | Building | Size, price | Recipe | Time |
  | --- | --- | --- | --- |
  | **Beet washer-slicer** | 2×2, $250 | 10 sugar beets + 4 water (back pipe) → 10 **cossettes** | 3 s |
  | **Diffuser** | 2×4, $500 | 10 cossettes + 12 water → 16 **raw juice** (front pipe) + 6 **wet pulp** (front belt); or 10 cossettes + 6 water + 6 **press water** (right side) → 18 raw juice + 6 wet pulp (click to pick) | 4 s |
  | **Pulp press** | 2×2, $300 | 6 wet pulp → 3 **pressed pulp** (front belt) + 6 press water (front pipe) | 2 s |
  | **Pulp dryer** | 3×2, $400 | 3 pressed pulp + 2 steam (back pipe) → 2 **dried beet pulp** | 3 s |
- The **Cattle barn** learns *Feed the cows beet pulp* (8 dried beet pulp + 20 water → 22 milk + 2 manure, 20 s).
- Raw juice sells at the Liquids buyer for $0.30 a unit until the sugar end (lime, carbonation,
  evaporators, vacuum pans, centrifugals) arrives. 10 beets with press water recycled make 18 raw juice
  and 2 dried beet pulp ($11.40), against $10 for the beets.
- Five new items (sugar beets $1, cossettes $1, wet beet pulp $1, pressed beet pulp $1, dried beet pulp $3)
  and two fluids (raw beet juice, pulp press water). Drawings for each building: a wash flume and slicing
  drum, a long twin-screw trough with juice browning toward the back, a round screw-press basket, and a
  rotary drum dryer with a burner.
- **Building menu fix:** on a tab with ten buildings (Logistics) the row was wider than the window and
  pushed the menu right, so Storage and the Hoe and Plant buttons were off screen. The menu now stays
  centred, full tabs use slightly smaller button text, and all 17 tabs fit.
- *Know-how* now needs 40 technologies.
- 622 tests.

## 2026-12-19

- **Corn dry mill** (M13), a new research after Flour mill (60 corn meal + 40 planks + 30 bricks, or
  90 RP). Two new buildings on the **Mills** tab (keys 5 and 6):
  | Building | Size, price | Recipe | Time |
  | --- | --- | --- | --- |
  | **Degerminator** | 2×3, $400 | 10 tempered corn → 7 **tail stock** (front) + 3 **through stock** (back) | 3 s |
  | **Gravity table** | 2×2, $250 | 6 through stock → 2 germ (front) + 4 **hominy feed** (back) | 3 s |
  Machines you already have learn the rest (click to pick): the **Tempering bin** *Temper corn* (10 corn +
  3 water → 10 **tempered corn**, 4 s), the **Plansifter** *Sift tail stock* (7 tail stock → 5 **corn grits**
  front + 2 **corn flour** back, 2 s), the **Reduction rolls** *Grind grits into corn flour* (5 → 5, 3 s) and
  the **Cattle barn** *Feed the cows hominy feed* (8 hominy feed + 20 water → 22 milk + 2 manure, 20 s).
- 10 corn makes 5 grits, 2 corn flour, 1 germ and 2 hominy feed ($38), against $30 through the
  Hammermill and $25 through the Grinder. The germ is the same germ the wet mill makes, so it goes on
  to the Dryer and the screw press for corn oil.
- Six new items: tempered corn ($1), tail stock ($2), through stock ($1), corn grits ($5), corn flour ($3)
  and hominy feed ($2). Drawings for the degerminator (a screened drum with a cone rotor, motor at the
  back, tail gate at the front) and the gravity table (a tilted riffled deck, germ gathering on one side).
- *Know-how* now needs 39 technologies.
- 611 tests.

## 2026-12-18

- **Dry-grind ethanol** (M13, first part of the corn dry mill line), a new research after Fermentation
  (60 distillers grains + 40 planks + 40 bricks, or 150 RP). Four new buildings on the Fermentation tab
  (keys 6 to 9):
  | Building | Size, price | Recipe | Time |
  | --- | --- | --- | --- |
  | **Slurry tank** | 3×2, $300 | 10 corn meal + 20 water (back) → 20 **corn mash**; or 10 corn meal + 12 water + 8 **thin stillage** (backset, right side) → 20 corn mash (click to pick) | 3 s |
  | **Decanter centrifuge** | 3×2, $450 | 20 whole stillage → 3 **wet cake** (front belt) + 16 thin stillage (front pipe) | 2 s |
  | **Stillage evaporator** | 2×3, $500 | 20 thin stillage + 6 steam (right side) → 6 **stillage syrup** | 4 s |
  | **Corn oil centrifuge** | 2×2, $350 | 10 stillage syrup → 9 **de-oiled syrup** (front) + 1 crude corn oil (left side) | 2 s |
  Existing machines learn the rest (click to pick): the **Jet cooker** *Cook corn mash* (20 mash + 4 steam →
  20 **liquefied mash**, 1 s), the **Fermenter** *Ferment corn mash* (20 liquefied mash → 20 beer + 10 CO2,
  20 s) and the **Dryer** *Dry wet cake with syrup* (3 wet cake + 4 de-oiled syrup → 4 distillers grains, 3 s).
- 20 whole stillage now makes 4 distillers grains and about 0.5 crude corn oil through the decanter line,
  against 2 distillers grains from drying it whole.
- One new item (wet distillers grains, $2, sells at a Market stall) and five new fluids (corn mash,
  liquefied mash, thin stillage, stillage syrup, de-oiled syrup; de-oiled syrup sells at the Liquids buyer).
  Drawings for the slurry tank (mash tank with a mixer bridge and meal hopper), decanter (tapered bowl
  with a motor) and corn oil centrifuge (disc stack with a drop of oil); the evaporator reuses the
  evaporator drawing.
- *Know-how* now needs 38 technologies.
- 600 tests.

## 2026-12-17

- **Flour mill** (M13), a new research after Pipes and pumps (60 flour + 40 planks + 30 bricks, or
  80 RP), and a new **Mills** tab after Crush with four buildings (keys 1 to 4):
  | Building | Size, price | Recipe | Time |
  | --- | --- | --- | --- |
  | **Tempering bin** | 2×2, $200 | 10 wheat + 5 water (back pipe) → 10 **tempered wheat** | 4 s |
  | **Break roll stand** | 2×2, $300 | 5 tempered wheat → 5 **break stock** (fluted rolls) | 2 s |
  | **Plansifter** | 2×2, $250 | 10 break stock → 9 **middlings** (front) + 1 bran (back); or 9 reduced stock → 8 flour (front) + 1 **millfeed** (back) (click to pick) | 2 s |
  | **Reduction roll stand** | 2×2, $300 | 9 middlings → 9 **reduced stock** (smooth rolls) | 3 s |
  10 wheat makes 8 flour, 1 bran and 1 millfeed ($27); the Grinder gets 7.5 flour and 2.5 bran ($25).
- The **Cattle barn** learns *Feed the cows millfeed*: 8 millfeed + 20 water → 20 milk + 2 manure (20 s).
- Five new items: tempered wheat ($1), break stock, middlings, reduced stock and millfeed ($2). A drawing
  for each building: a round bin with a water spray ring, roll stands with fluted (break) or smooth
  (reduction) rolls, and a square sieve stack hung from four rods.
- Building-menu tabs are a little narrower so all 16 fit across the window (Storage was cut off).
- *Know-how* now needs 37 technologies.
- 586 tests.

## 2026-12-16

- **Feed mill** (M13), a new research after Livestock (60 corn meal + 40 planks + 30 bricks, or
  100 RP). The Animals tab is now **Animals & feed**, with five new buildings (keys 5 to 9):
  | Building | Size, price | Recipe | Time |
  | --- | --- | --- | --- |
  | **Hammermill** | 2×2, $250 | 5 corn → 5 **corn meal** (no bran) | 2 s |
  | **Batch mixer** | 3×2, $350 | 4 corn meal + 2 gluten feed → 6 **cattle mash**; or 4 corn meal + 2 soybean meal → 6 **hog mash**; or 3 corn meal + 2 wheat + 1 soybean meal → 6 **poultry mash** (click to pick) | 4 s |
  | **Pellet mill** | 2×3, $450 | 6 mash + 2 steam (back pipe) → 6 **hot pellets** of that kind | 3 s |
  | **Pellet cooler** | 2×2, $250 | 6 hot pellets → 6 **cooled pellets** | 4 s |
  | **Pellet screener** | 2×2, $200 | 6 cooled pellets → 5 **feed** (front) + 1 mash of fines (back belt, back to the pellet mill) | 2 s |
- Species feeds for the barns (the grain recipes stay the default; click a barn to switch):
  | Barn | Recipe | Time |
  | --- | --- | --- |
  | Cattle barn | 3 cattle feed + 20 water → 36 milk + 2 manure (premium feed gives 30 from 4) | 20 s |
  | Cattle barn | 6 cattle feed + 40 water → 1 steer + 6 manure (corn and gluten feed take 60 s) | 40 s |
  | Pig barn | 3 hog feed + 10 water → 1 market hog + 2 manure (corn and soy meal take 30 s) | 20 s |
  | Chicken coop | 3 poultry feed + 5 water → 6 eggs + 1 manure (corn gives 4) | 15 s |
  | Chicken coop | 2 poultry feed + 5 water → 1 broilers + 1 manure (corn and soy meal take 20 s) | 15 s |
- Twelve new items: cattle, hog and poultry mash ($3), hot pellets ($4), cooled pellets ($4) and feed ($5).
  A drawing for each building: a hammer rotor in a screened chamber with a grain hopper, a ribbon-mixer
  trough under three weigh hoppers, a steam conditioner barrel beside a ring die with two rollers, a
  louvred cooling bin with its fan, and a mesh sieve deck over a fines pan.
- *Know-how* now needs 36 technologies.
- 577 tests.

## 2026-12-15

- **Egg products** (M12, eggs), a new research after Milk powders (60 eggs + 40 planks + 30 bricks, or
  120 RP). The Dairy tab is now **Dairy & eggs**, with three new buildings (keys 7, 8 and 9):
  | Building | Size, price | Recipe | Time |
  | --- | --- | --- | --- |
  | **Egg washer-candler** | 2×2, $300 | 12 eggs + 4 water (back pipe) → 10 **graded eggs** (front belt) + 2 **cracked eggs** (back belt) | 4 s |
  | **Egg breaker** | 2×2, $350 | 6 cracked eggs → 12 **liquid egg** (front pipe) + 1 **eggshells** (front belt); or 6 whole eggs, same out (click to pick) | 3 s |
  | **Egg pasteurizer** | 2×3, $400 | 20 liquid egg (back) + 2 steam (right side) → 20 **pasteurized egg** (front pipe) | 3 s |
  The **Spray dryer** learns *Spray-dry liquid egg*: 40 pasteurized egg + 6 steam → 4 **egg powder** (8 s).
  The **Chicken coop** learns *Feed the hens corn and shell grit*: 4 corn + 1 eggshells + 5 water → 5 eggs
  + 1 manure (plain corn gives 4 eggs).
- 12 loose eggs ($36) grade into $42 of cartons and cracked eggs; 20 cracked eggs ($20) end up as $80 of
  egg powder.
- New fluids liquid egg ($0.60) and pasteurized egg ($1), both sold at the Liquids buyer. New items graded
  eggs ($4), cracked eggs ($1), eggshells ($1) and egg powder ($20). New icons for an egg (Eggs now use
  it), an egg carton, a cracked egg and eggshells, and a drawing for each building: a spray hood with
  brushes over a candling light, a carousel of cracking cups beside a yolk trough, and a balance tank with
  a plate pack and a long holding tube.
- *Know-how* now needs 35 technologies.
- 565 tests.

## 2026-12-14

- **Milk powders** (M12, dairy part 2), a new research after Dairy (20 cheese + 40 planks + 30 bricks,
  or 120 RP). Two buildings join the **Dairy** tab (keys 5 and 6):
  | Building | Size, price | Recipe | Time |
  | --- | --- | --- | --- |
  | **Ultrafiltration skid** | 2×3, $450 | 40 whey (back) → 8 **whey concentrate** (front pipe) + 32 **permeate** (left-side pipe) | 6 s |
  | **Spray dryer** | 3×3, $600 | 40 skim milk (back) + 6 steam (right side) → 4 **milk powder** (front belt); or 20 whey concentrate + 6 steam → 2 **whey protein** (click to pick) | 8 s |
  40 whey ($8) filters into about $14 of concentrate and permeate; 40 skim milk ($48) dries into $64 of
  milk powder; 20 whey concentrate ($30) dries into $48 of whey protein.
- New fluids whey concentrate ($1.50) and permeate ($0.05), both sold at the Liquids buyer. New items
  milk powder ($16) and whey protein ($24), sold at a Market stall. A drawing for each building: a rack
  of membrane housings between two manifolds, and a drying chamber with its atomizer wheel, a cyclone
  and powder bags.
- *Know-how* now needs 34 technologies.
- 553 tests.

## 2026-12-13

- **Dairy** (M12, first part), a new research after Livestock (60 corn + 40 planks + 30 bricks, or
  100 RP), and a new **Dairy** tab after Rendering. Four buildings take the cattle barn's milk by pipe:
  | Building | Size, price | Recipe | Time |
  | --- | --- | --- | --- |
  | **Cream separator** | 2×2, $350 | 20 milk (back) → 16 **skim milk** (front pipe) + 4 **cream** (left-side pipe) | 4 s |
  | **HTST pasteurizer** | 2×3, $400 | 20 milk (back) + 2 steam (right side) → 20 **pasteurized milk** (front pipe) | 3 s |
  | **Cheese vat** | 3×3, $500 | 40 pasteurized milk (back) → 4 **cheese** (front belt) + 36 **whey** (front pipe) | 30 s |
  | **Butter churn** | 2×2, $300 | 20 cream (back) → 5 **butter** (front belt) + 15 **buttermilk** (front pipe) | 12 s |
  20 milk ($30) separates into $43 of skim and cream; 40 pasteurized milk ($88) becomes $119 of cheese
  and whey; 20 cream ($120) becomes $148 of butter and buttermilk.
- New fluids skim milk ($1.20), cream ($6), pasteurized milk ($2.20), whey ($0.20) and buttermilk
  ($0.50), all sold at the Liquids buyer. New items cheese ($28, a new cheese-wheel icon) and butter
  ($28). A drawing for each building: a disc-stack centrifuge, a plate heat exchanger with its holding
  tube and diversion valve, a double-O vat with curd knives and a draining table, a churn drum.
- Menu tab buttons are a little narrower again so the 15 tabs fit.
- *Know-how* now needs 33 technologies.

## 2026-12-12

- **Rendering** (M12), a new research after Beef line (40 offal + 40 planks + 30 bricks, or 120 RP), and
  a new **Rendering** tab after Meat. Four buildings turn the meat line's leftovers into products, all
  with steam piped in:
  | Building | Size, price | Recipe | Time |
  | --- | --- | --- | --- |
  | **Rendering cooker** | 3×3, $500 | 4 offal + 6 steam (back) → 2 **greaves** (front belt) + 4 **tallow** (front pipe); or 2 fat trim + 2 bone + 6 steam → 2 greaves + 8 tallow (click to pick) | 10 s |
  | **Crackling press** | 2×2, $300 | 2 greaves → 2 **meat and bone meal** + 3 tallow (front pipe) | 4 s |
  | **Blood dryer** | 2×3, $400 | 20 blood (back) + 6 steam (right side) → 2 **blood meal** | 6 s |
  | **Feather hydrolyzer** | 2×2, $350 | 6 feathers + 6 steam (back) → 3 **feather meal** (10 s); or 6 hog hair → 3 feather meal (12 s) | |
  Four offal ($8) become about $13 of meal and tallow, 20 blood ($4) becomes $10 of blood meal, and six
  feathers ($6) become $12 of feather meal.
- New fluid **tallow** ($0.40 a unit at the Liquids buyer). New items greaves ($3), meat and bone meal
  ($5), blood meal ($5), feather meal ($4). A drawing for each building: a steam-jacketed cooker drum
  with its tallow pan, a screw press and hammer mill, a ring dryer, a bolted pressure vessel.
- Menu tab buttons are a little narrower so the 14 tabs fit.
- *Know-how* now needs 32 technologies.
- 533 tests.

## 2026-12-11

- **Poultry line** (M12), a new research after Pork line (40 chicken + 40 planks + 20 bricks, or 100 RP).
  The stun box, scalder-dehairer, evisceration table and fabrication room each learn a broiler recipe
  (click a station to switch it), and one new building joins:
  | Step | Station | In → out | Time |
  | --- | --- | --- | --- |
  | Stun and bleed | Stun and bleed station | 1 crate of broilers → 1 bled broilers + 2 **blood** (pipe, front) | 3 s |
  | Scald and pick | Scalder-dehairer | 1 bled broilers + 6 **water** (pipe, back) → 1 picked broilers + 2 **feathers** (back) | 4 s |
  | Eviscerate | Evisceration table | 1 picked broilers → 1 warm broiler carcasses + 1 **giblets** + 1 offal (back) | 4 s |
  | Chill | **Immersion chiller** (new, 2×3, $350) | 1 warm broiler carcasses + 5 **water** (pipe, back) → 1 chilled broiler carcasses | 10 s |
  | Cut up | Fabrication room | 1 chilled broiler carcasses → 2 **chicken breast** (front) + 2 **chicken legs** + 2 **chicken wings** + 1 **chicken frames** (back) | 6 s |
  | Franks | Sausage kitchen | 4 chicken frames + 1 casings → 4 **chicken franks** | 6 s |
  A crate is worth about $25 down the line against $18 from the packing plant; franks turn $6 of
  frames and casings into $16.
- New items: bled broilers, picked broilers, warm and chilled broiler carcasses, feathers ($1),
  giblets ($2), chicken breast ($4), chicken legs ($3), chicken wings ($2), chicken frames ($1),
  chicken franks ($4). New icons for a dressed bird, a feather, a wing and a breast fillet, and a
  drawing for the immersion chiller (an ice-water trough with an auger turning birds through it).
- The Meat tab is now full (10 buildings, keys 1–0).
- *Know-how* now needs 31 technologies.
- 523 tests.

## 2026-12-10

- **Pork line** (M12), a new research after Beef line (20 pork + 40 planks + 20 bricks, or 120 RP).
  The beef stations learn a hog recipe each (click one to switch it), and three new buildings join:
  | Step | Station | In → out | Time |
  | --- | --- | --- | --- |
  | Stun and bleed | Stun and bleed station | 1 market hog → 1 bled hog + 4 **blood** (pipe, front) | 4 s |
  | Scald and dehair | **Scalder-dehairer** (new, 3×3, $350) | 1 bled hog + 10 **water** (pipe, back) → 1 dehaired hog + 2 **hog hair** (back) | 6 s |
  | Eviscerate | Evisceration table | 1 dehaired hog → 1 warm hog carcass + 1 **casings** + 1 offal (back) | 6 s |
  | Chill | Chill cooler | 1 warm hog carcass → 1 chilled hog carcass | 20 s |
  | Cut | Fabrication room | 1 chilled hog carcass → 4 pork + 1 fat trim + 1 bone (back) | 8 s |
  | Smoke | **Smokehouse** (new, 2×2, $300) | 4 pork + 1 log → 3 **smoked ham** (30 s), or 3 pork + 1 log → 4 **bacon** (24 s) | |
  | Sausage | **Sausage kitchen** (new, 2×2, $300) | 2 pork + 1 fat trim + 1 casings → 5 **sausage** | 8 s |
  A hog is worth about $58 down the line against $24 from the packing plant; smoking and sausage add
  about half again.
- New **Meat** tab in the build menu (after Animals): the packing plant and every meat station
  moved there, so the Animals tab keeps barns, coop and spreader. Menu tabs are a little narrower to fit.
- New items: bled hog, dehaired hog, warm and chilled hog carcass, hog hair ($1), casings ($2),
  smoked ham ($26), bacon ($13), sausage ($8). New icons for casings, ham, bacon and sausage, and a
  drawing for each new building.
- *Know-how* now needs 30 technologies.
- 515 tests.

## 2026-12-09

- **Beef line** (M12), a new research after Livestock (20 beef + 60 planks + 30 bricks, or 150 RP).
  Five stations on the Animals tab take a steer apart the way a real beef plant does:
  | Station | Size, price | Step | Time |
  | --- | --- | --- | --- |
  | Stun and bleed station | 2×2, $250 | 1 fed steer → 1 bled carcass + 10 **blood** (piped out the front) | 6 s |
  | Hide puller | 2×2, $250 | 1 bled carcass → 1 skinned carcass + 1 **cattle hide** (out the back) | 6 s |
  | Evisceration table | 2×2, $250 | 1 skinned carcass → 1 warm beef sides + 3 **offal** (out the back) | 8 s |
  | Chill cooler | 3×3, $500 | 1 warm beef sides → 1 chilled beef sides | 30 s |
  | Fabrication room | 3×3, $400 | 1 chilled beef sides → 8 beef + 2 **fat trim** + 2 **bone** (out the back) | 10 s |
  The cooler is the slow step: about five coolers keep one line busy. A steer is worth about $142
  this way against $90 from the packing plant (which still works as the simple route).
- New items: bled carcass, skinned carcass, warm and chilled beef sides, cattle hide ($8), offal ($2),
  fat trim ($2), bone ($1). New fluid **blood** ($0.20 a unit at the Liquids buyer, until rendering
  turns it into blood meal). New icons for carcasses, sides, hides and bone, and a drawing for each station.
- Fix: the **Bright ideas** achievement ("research your first technology") had been asking for 27
  technologies since the refinery nights. It unlocks on the first one again. *Know-how* now needs 29.
- 506 tests.

## 2026-12-08

- **Animals as products** (M12): barns now raise live animals that go to a processing plant.
  - **Pig barn** raises **market hogs** (4 corn + 4 soybean or germ meal + 10 water → 1 hog + 2
    manure, 30 s) instead of making pork directly.
  - **Cattle barn** can now **finish a steer** as well as give milk: 10 distillers grains, or 6 corn
    + 6 gluten feed, + 40 water → 1 fed steer + 6 manure (60 s). Click the barn to pick.
  - **Chicken coop** can **raise broilers** as well as lay eggs: 4 corn + 2 soybean meal + 5 water →
    1 crate of broilers + 1 manure (20 s).
  - New **Packing plant** (3×3, $600): 1 hog → 2 pork (6 s), 1 steer → 6 beef (12 s), 1 crate of
    broilers → 6 chicken (4 s). New items **Beef** ($15) and **Chicken** ($3); live animals sell
    too (steer $70, hog $20, broilers $14), but meat is always worth more.
  - Barns and coops send **manure out the back** (like the mills' co-products), so it no longer
    rides the front belt and jams the chute into the packing plant.
  - New **Animals** tab in the build menu: barns, coop, manure spreader and packing plant moved
    there from Farming. All of it comes with the **Livestock** research, so saves that already have
    it get the packing plant straight away.
  - New icons: live animal, bird, steak and drumstick; a drawing for the packing plant.
- 499 tests.

## 2026-12-07

- **Crush orders** (M11), two new contracts on the contracts map (C):
  - **Meal for the feed mills** (after Farm shop): truck 120 soybean meal, 40 canola meal and
    40 sunflower meal to Millbrook's freight depot. $6,000, 220 RP and 60 soybeans.
  - **Salad oil and lecithin for Kingsport** (after Meal for the feed mills and Kingsport's ethanol
    order): train 40 salad oil drums and 30 lecithin to Kingsport's goods yard. $18,000, 500 RP,
    40 canola seed and 40 sunflower seed.
- **Salad oil drum**: the drum filler's new recipe *Fill a salad oil drum* takes 20 RBD oil
  (unlocked by Edible oil refining; the drum filler itself still comes with Fermentation). A drum
  is worth $24 at a market stall, against $18 for the same oil piped to the Liquids buyer.
- Fix: the **Open for business** achievement ("finish your first contract") had been asking for
  every contract since the truck-contract night. It now unlocks on the first one again.
  *Pillar of the village* now counts 23 contracts.
- 493 tests.

## 2026-12-06

- **Sunflowers and canola** (M11): two new oilseed crops. P cycles wheat → corn → soybeans → canola →
  sunflowers. Canola is a cool-season crop (grows best in spring and fall, likes moist ground);
  sunflowers like summer and take drier ground. Each has its own plant drawing: canola flowers in
  yellow clusters and sets thin pods; sunflowers open a big yellow head that turns brown and nods.
- **Prepress–solvent crushing**, the way canola and sunflower plants work (Process flows tab):
  seed → **Conditioner-flaker** (steam) → **Screw press** prepress (most of the oil out the front, a
  **press cake** out on the belt) → **Solvent extractor** (cake + hexane → miscella + marc) →
  **Desolventizer-toaster** (meal) and **Miscella stripper** (the rest of the oil, hexane back).
  Each seed keeps its own cake, marc, miscella and crude oil, so a pipe never mixes oils before the
  refinery. 10 canola seed → 30 crude canola oil + 6 canola meal; 10 sunflower seed → 28 crude
  sunflower oil + 6 sunflower meal (soybeans: 20 oil + 7 meal + 1 hulls).
- **Crude canola oil** ($0.25 a unit) and **crude sunflower oil** ($0.30) sell at the Liquids buyer or go
  into the shared **Degummer** with soybean and corn oil, on to RBD oil.
- **Corn germ joins the same line**: screw press recipe *Prepress germ flakes* (4 flakes → 12 crude
  corn oil + 3 germ press cake), then extraction gives 6 more: 18 oil in all against 16 from pressing
  alone, plus 2 germ meal.
- New research **Oilseeds** (after Oilseed crushing; 40 soybean meal + 40 planks or 120 RP) unlocks
  the 16 new recipes and **puts 20 canola seed and 20 sunflower seed in your pockets**. Technologies can
  now give items when done (`ResearchDef.grants`); the research panel shows "Gives you" and the
  toast says what landed in your pockets. *Know-how* now needs 28 technologies.
- The soybean miscella is now called *Soybean miscella*. The planner (B) breaks ties between equally
  simple recipes in data order, so its default plan no longer depends on sort luck.
- 488 tests.

## 2026-12-05 (night, continued: recipe planner and animals)

- **Recipe browser and planner (B):** search any item or fluid; see every recipe that makes or uses it
  and on which machine; plan a rate a minute and get every step back to raw inputs: machines per step
  (and how many are really needed), field tiles for crops, total buildings, what comes in from outside
  and what comes out on the side. Switch the recipe for anything with alternatives
  (`ProductionPlanner`, tested).
- **Animals** (research **Livestock**, after Co-products, Farming tab): **Cattle barn** (water in the
  back; corn gluten feed, distillers grains or premium feed → **milk** piped out the front, plus
  manure), **Pig barn** (corn + soy meal or germ meal → **pork** + manure), **Chicken coop** (corn →
  **eggs** + manure), and the **Manure spreader**, which spreads manure on the least fertile field tile
  within 6 tiles (+10% fertility each). Milk sells at the Liquids buyer. New local order **Farm shop**
  (30 pork + 80 eggs).
- **Real process flows:** researched US food plants (oilseed crushing, meat and rendering, dairy, eggs,
  dry milling and ethanol, flour, beet sugar, potatoes, feed milling) from EPA AP-42, USDA, extension
  and handbook sources; summarised with yields and sources in a new **Process flows** tab in the
  design doc, and turned into roadmap milestones **M11 Crush plant**, **M12 Animal processing** and
  **M13 Feed mill and other food plants**.
- **M11 Crush plant** (new **Crush** tab; research **Oilseed crushing** after Refining and Oil refining,
  then **Edible oil refining**):
  - Prep: **Cracker-dehuller** (soybeans → cracked soybeans + hulls), **Conditioner-flaker** (steam;
    soybeans or dried corn germ → flakes).
  - Soybean extraction with a real **hexane loop**: **Solvent extractor** (flakes + hexane → miscella +
    wet marc), **Desolventizer-toaster** (marc + steam → soybean meal, hexane back), **Miscella
    stripper** (miscella + steam on the right → crude soybean oil out the front, hexane out the left).
    About 5% of the hexane is lost each round; a **Solvent tank** (Fluids tab) buys makeup hexane at
    $0.50 a unit while the pipes have room (`BuildingDef.fluid_supply`).
  - **Screw press**: germ flakes → crude corn oil (16, the most of any germ route) + germ meal.
  - **Edible oil refinery**, shared by soybean and corn oil: **Degummer** (water on the right; wet gums
    off the left → dryer → **lecithin**), **Neutralizer** (soapstock off), **Bleacher** (clay in, spent
    clay out), **Deodorizer** (steam on the right; deodorizer distillate off) → **Refined vegetable oil
    (RBD)**, $0.90 a unit against $0.25 crude.
  - Feed mixer recipe *Blend hulls back into 44% meal*. Soy meal is now called Soybean meal.
- 477 tests. The belt stress test (10,000 items under 4 ms a tick) tripped once at 4.1 ms on this
  machine and passed on rerun.

## 2026-12-05 (night, continued: the wet mill and refinery as real unit operations)

- Blake: missing hydrocyclones, starch cyclonettes, jets in the refinery, holding tanks, and the rest of
  the refinery. Rebuilt both ends of the plant as their real unit operations:
  - **Wet mill:** steep tank → **first grind** (cracked corn slurry) → **Germ hydrocyclones** (germ off)
    → **Fiber screens** (second grind with wash water on the right side; fiber off) → **primary
    centrifuge** (crude starch slurry, gluten slurry off the side) → **Starch washing cyclonettes**
    (wash water in on the right; washed starch slurry out the front, **process water** off the side).
    Steep tanks can run on recycled process water (*Steep corn in process water*).
  - **Refinery:** **Boiler** (water + a log → steam, Fluids tab) → **Jet cooker** (starch slurry + steam
    on the right) → **Liquefaction holding tank** → **Saccharification tank** (30 s: glucose liquor) →
    **Precoat filter** (filter cake off) → **Carbon column** → ion exchange (the purifier, *Ion-exchange
    the liquor*) → **Evaporator** (steam in on the right; glucose syrup out, condensate as process
    water off the side).
  - Fermenters now take dilute **glucose liquor** straight from saccharification, as wet-mill
    fermentation does; refined glucose syrup is for food products (isomerizer, hydrogenator, drums).
    Maltodextrin is spray-dried from liquefied starch.
  - The shortcut **enzyme reactor** is gone.
- Machines can take a **second fluid in on their right side** (`BuildingDef.side_fluid_in`,
  `RecipeDef.fluid_side_in`), drawn as a pale grey pipe stub.
- Research: **Wet milling** unlocks the new front-end units; **Refining** the boiler, jet cooker and
  tanks; new **Syrup refining** the filter, carbon column, ion exchange and evaporator. Lactic acid
  now needs Syrup refining.
- Tabs: new **Fermentation** tab (fermenter, column, CO2 compressor, polymerizer, crystallizer); the oil
  refiner moved to Wet mill. No tab has more than 10 buildings.
- Save format 32: enzyme reactors are removed and refunded ($400 each); machines whose recipes changed
  restart their current craft.
- 460 tests.

## 2026-12-05 (night, continued: M9 Refinery begins — ethanol and distillers grains)

- Blake: refinery and ethanol too, along with the germ and feed. New milestone **M9 Refinery** in the
  design doc's roadmap.
- New research **Fermentation** (after Refining) unlocks:
  - **Fermenter** (Wet mill tab, $500, 3x3): *Ferment glucose into beer* (20 glucose syrup → 20 beer,
    15 s). The most contamination-prone machine in the game (risk 1.4), like a real fermenter.
  - **Distillation column** ($600, 2x2, side outlet): *Distill beer into ethanol* (20 beer → 6
    ethanol out the front, 14 whole stillage out the left side, 4 s).
  - Dryer recipe *Dry stillage into distillers grains* (20 stillage → 2 DDGS).
- **Ethanol** sells for $5 a unit at the buyer, now called the **Liquids buyer**. From 20 glucose syrup
  ($26 as syrup) you get about $37 as ethanol plus distillers grains.
- New local order **Distillers grains for the dairies** (60 DDGS, after the soy meal order): $3,500,
  160 RP, 100 corn. *Pillar of the village* now needs 16 contracts, *Know-how* 13 technologies.
- **Drum filler** (Fluids tab, $200, with Fermentation): fills 20 ethanol into an **Ethanol drum** (an
  item worth $110), so ethanol can travel by belt, truck or train. New train order **Fuel ethanol for
  Kingsport** (40 drums to Kingsport's goods yard, after the dairy order): $9,000, 300 RP, 150 corn.
  *Pillar of the village* now needs 17 contracts.
- **M10 Bio-industry** added to the roadmap (Blake: lactic acid, sweeteners, enzymes, more
  fermentations). First piece, **lactic acid**: research **Lactic acid** (after Fermentation) adds a
  fermenter recipe *Ferment lactic broth* (20 glucose syrup → 20 lactic broth, 18 s) and the
  **Purifier** (Wet mill tab, $700, 2x2): *Purify lactic acid* (20 broth → 8 lactic acid). Lactic acid
  sells at the Liquids buyer for $6 a unit ($48 from 20 syrup, against about $37 as ethanol and
  distillers grains). *Know-how* now needs 14 technologies.
- **M9 Refinery, the rest:**
  - **Germ line** (research **Oil refining**, after Co-products): dryer recipe *Dry germ*; oil press
    recipe *Press dried germ* (14 oil instead of 10); **Oil refiner** turns crude corn oil (renamed
    from Corn oil) into **Refined corn oil** ($0.70 a unit against $0.25).
  - **CO2** (research **CO2 capture**, after Fermentation): fermenting glucose now also gives off CO2 from
    the fermenter's new left-side outlet. CO2 is a gas (`FluidDef.vents`): unpiped, it's let off into
    the air and the fermenter carries on. Piped into a **CO2 compressor** it becomes **Liquid CO2**
    ($3 a unit).
  - **Isomerization** (after Enzymes): the **Isomerizer** turns 40 glucose syrup and 1 enzyme into 40
    **High-fructose syrup** ($2 a unit); the drum filler can fill **Syrup drums**.
  - **Brightwater**, a new river town about 300 tiles out with a goods yard, and its train order
    *Syrup and feed for Brightwater* (30 syrup drums + 80 distillers grains, after Kingsport's ethanol).
- **M10 enzymes** (research **Enzymes**, after Lactic acid): fermenter recipe *Grow enzymes*, purifier
  recipe *Recover enzymes* → **Enzymes** (an item).
- New **Refinery** building tab: enzyme reactor, fermenter, distillation column, purifier, oil refiner,
  CO2 compressor, isomerizer (the Wet mill tab had grown to 13).
- **M10 Bio-industry, the rest** (all research after Fermentation, on the Refinery tab):
  - **Bioplastics:** **Polymerizer** turns 20 lactic acid into 4 **PLA pellets** ($35 each).
  - **Citric acid:** fermenter recipe *Ferment citric broth (mould)*; **Crystallizer** makes **Citric
    acid** crystals.
  - **Amino acids:** fermenter recipe *Ferment lysine broth*, dryer *Dry lysine*; feed mixer *Mix
    premium feed* (4 gluten feed + 1 lysine → 5 **Premium feed**).
  - **Sweeteners:** enzyme reactor *Partly break down starch* → maltodextrin syrup, dryer → **Maltodextrin**;
    **Hydrogenator** turns glucose into **Sorbitol** (sells as a liquid); isomerizer *Turn fructose
    into allulose* (with enzymes) and crystallizer → **Allulose**, a rare low-calorie sugar ($40).
  - **Yeast:** fermenter *Grow yeast*, dryer *Dry yeast* → **Baker's yeast**; fermenter *Ferment glucose
    with added yeast*: faster, more beer and CO2.
  - **Ironbridge**, an industrial city about 480 tiles out, with two train orders: *Plastics and acids*
    (60 PLA + 60 citric acid) and *Sweeteners and enzymes* (maltodextrin, allulose, enzymes, premium
    feed, yeast).
- *Pillar of the village* now needs 20 contracts, *Know-how* 22 technologies.
- 22 new tests (457 total).

## 2026-12-05 (late: slurries in pipes, production stats, machine status)

- **Wet mill in pipes** (roadmap: *move more intermediates as slurry in pipes*). Machines can have a
  second fluid outlet on their **left side** for a liquid co-product (`BuildingDef.side_fluid_port`,
  `RecipeDef.fluid_side_out`, drawn as an amber pipe stub). The **steep tank** pipes **steeped corn
  slurry** out the front and steepwater out the side; the **wet grinder** takes the slurry by pipe (no
  more steeped corn items or extra water); the **centrifuge** pipes starch slurry out the front and
  **gluten slurry** out the side; the **dryer** has a new recipe, *Dry gluten slurry* (20 → 2 gluten).
  Same yields as before. Save format 31: steeped corn items become corn; wet-mill machines restart
  their current craft.
- **Production panel (L):** every item and fluid made or used lately, with made, used and net per
  minute over the last minute or ten minutes (green piles up, red runs down). Counts machine products
  and ingredients (fluids too), harvests, gathering and contract deliveries (`ProductionStats`; not
  saved).
- **Machines explain themselves:** the hover card says exactly why a machine is stopped (which
  ingredient or fluid it waits for, what is backing up and from which outlet, power, contamination),
  how busy it has been lately, and what it makes a minute at full speed. A yellow badge marks
  machines stopped for want of turning power; machines that make only a fluid show a drop of its
  colour.
- Fixed: hovering or clicking a steep tank or centrifuge would have crashed after the slurry change.
- The build hint reads "1–9, 0" when a tab has ten buildings.
- **Plane destinations:** click an airstrip or airport to choose where its planes fly: *Any open air
  order* (the default) or a town that buys by air. Planes for one order never count against another.
  Stored in the base's setting (no save format change). *Airlift to Stonecross* now opens after
  Saltmere's order, alongside Highmoor's, so two air orders can run at once (Airports still needs
  Highmoor done).
- **Airline polish:** ships and planes out on their routes show as small arrows on the minimap and the
  big map (M); a rising engine note on take-off and a falling one on landing. Three new achievements:
  **First flight** (build a plane), **Airline** (have six planes), **Shipwright** (launch a ship) —
  new `planes` and `ships` goals.
- **Soybeans**, a third crop (design doc: crops widen the tree beside corn). Low bushes, green while
  growing, tan with pods when ripe; easy on the soil (fertility use 0.03 against corn's 0.08). The oil
  press has a second recipe, **Crush soybeans** (4 → 3 soy meal + 8 soy oil, piped out the front like
  corn oil; unlocked with Co-products). The first 20 seeds come from *Nothing goes to waste*, and a new
  local order **Soy meal for the piggeries** (90 soy meal, after it) pays $2,000, 90 RP and 40 more
  soybeans. *Pillar of the village* now needs all 15 contracts.
- **Oil buyer** (Fluids tab, $120, 2x2, unlocked with Co-products): a small vat on the pipes that sells
  corn oil and soy oil at $0.25 a unit, up to 20 units a second (`FluidDef.value`,
  `BuildingDef.fluid_market`, `MarketSystem`). Before this, oil had nowhere to go: once a tank filled,
  the oil press stopped, and germ backed up into the wet grinder. Other fluids aren't bought.
- **Refining, step one** (design doc tier 4): new research **Refining** (after Co-products) unlocks the
  **Enzyme reactor** (Wet mill tab, $400, 2x2): *Turn starch into glucose syrup* (20 starch slurry →
  15 glucose syrup, 5 s), piped in at the back and out at the front. Glucose syrup sells at the buyer
  (renamed **Oil and syrup buyer**) for $1.30 a unit: 20 slurry as syrup fetches about $19.50,
  a little more than the $18 its 3 dried starch fetch at a market stall. *Know-how* now needs all 12 technologies.
- Surplus **steepwater** sells at the buyer for $0.10 a unit (as corn steep liquor), so a full
  steepwater tank no longer has to stop the steep tank and the wet mill behind it.
- **Overflow valve** (Fluids tab, $25, unlocked with Pipes): a one-way valve that passes fluid on only
  while the pipe behind it is over 80% full, and never drains it below that
  (`BuildingDef.overflow_level` on a pump). Put one in front of a buyer to sell only the surplus.
- 29 new tests (435 total).

## 2026-12-05 (later: several planes, cargo planes and airports)

- Blake: there will be more than one plane, much bigger planes and airports. Tuning of cost, speed,
  load and orders is left for later.
- **Planes are data** (`AircraftDef`, `data/aircraft/`): capacity, speed, build cost and time, wait
  before take-off, and looks (size, colours, one or two engines). **Biplane**: 60 items, 20 tiles/s,
  40 planks + 20 fiber. **Cargo plane**: 200 items, 16 tiles/s, 100 planks + 50 fiber + 40 bricks,
  twin engines, 1.6x the size.
- **Several planes per base:** an air base (`BuildingDef.airstrip`) names the kind of plane it builds
  (`aircraft`) and has parking **stands** (`stands`, `stand_heading`), one plane each. It builds them
  one at a time, asking for the next plane's parts and for cargo for the built ones together. Planes on
  the ground load in turn (one fills, then the next) and fly on their own. `AirSystem.planes_of`,
  `building_at`, `built_count`, `plane_status`, `stand_pos`.
- Cargo the open air order no longer takes (it was finished another way, or the next order opened)
  goes back into the base's store instead of being flown to the wrong town.
- New research **Airports** (after Flight, once *Fresh bread for Highmoor* is done; 150 planks, 80 fiber,
  100 bricks, 150 RP) unlocks the **Airport** (Logistics tab, $6,000, 12x5): a tarmac runway, an apron
  with **three stands** for cargo planes, a terminal and a control tower.
- New far town **Stonecross** (about 650 tiles inland) and its order **Airlift to Stonecross** (400
  starch + 400 corn gluten feed) after Highmoor's: $15,000, 500 RP, 200 corn and bigger pockets.
- The air base card lists every stand's plane and what it's doing. Logistics now has ten buildings:
  **0** picks the tenth.
- Save format 30: each plane records its kind and stand. Format 29 planes load as biplanes on their
  airstrip's only stand.
- *Pillar of the village* now needs all 14 contracts; *Know-how* all 11 technologies.
- 8 new tests (406 total).

## 2026-12-05 (night: contract deliveries by air)

- Contracts can now ship by **air** (`ContractDef.route = &"air"`). An air contract takes only what your
  planes land at its town's **airfield**.
- New research **Flight** (after Shipbuilding, once *Ship's biscuit for Saltmere* is done; 80 planks,
  40 fiber, 20 bricks, 80 RP) unlocks the **Airstrip** (Logistics tab, $1,200, 6x2). Build it anywhere
  on open land. It takes only what it asks for, like a contract board: first **40 planks and 20 fiber**
  (frame and canvas), which it builds into a plane (15 s); then the goods the open air contract still
  needs. Feed it with belts and chutes, inserters or by hand.
- **Planes** (`AirSystem`): one per airstrip. A plane carries up to **60 items** (a ship takes 250) but
  flies at **20 tiles/s** (a ship sails at 6) in a **straight line** over land, water and hills, no route
  needed. It takes off when full, 20 s after loading starts, or at once if it carries all the contract
  still needs; the buyer takes the cargo on landing and the plane flies home. Several airstrips share
  the work and never carry more than the contract needs between them.
- New far town **Highmoor**, about 420 tiles out and inland (turned away from the sea; any way on land
  without one), with an **airfield** placed by the game when its contract opens (`TownSystem.find_inland_site`,
  `airfield_of`). Its contract **Fresh bread for Highmoor** (120 bread + 60 gluten, after Saltmere's)
  pays $8,000, 300 RP, 150 wheat and faster hand crafting. Air contracts have a plane icon on the
  contracts map.
- `PlaneView` draws a plane taking shape on its airstrip, parked on the runway, and flying its route:
  it grows a little and its shadow drops away as it climbs, then comes back down to land. New looks
  for the airstrip (runway, hangar, windsock) and the airfield (runway, terminal hut); hover cards for
  both; toasts for roll-out, take-off and landing.
- Save format 29: planes (`"planes"`). Older saves load with none.
- *Pillar of the village* now needs all 13 contracts; *Know-how* all 10 technologies.
- 16 new tests (398 total).

## 2026-12-04 (Blake: shipyards, and a sea, streams, bigger lakes and rivers)

- Blake: ships should be filled through a shipyard, and the world needs seas, lakes, rivers and streams,
  all natural. This replaces the harbour ship from earlier tonight.
- **New land (land version 2, new games):** a **sea** about 170 tiles from the start in a direction
  picked from the seed, behind a wavy coastline with bays, headlands, beaches and **islands** offshore.
  The land slopes down to a coastal plain, rivers are wider and longer and open into **estuaries** at
  the coast, **streams** (1–2 tiles wide) wind through the wetter country into rivers and lakes, and
  **lakes are bigger**. The farmer can wade across streams; ships can't use them. Rivers thin out
  before they reach the start, so the start is never ringed by water. `Terrain.is_sea`, `is_stream`,
  `is_navigable`, `sea_direction`, `has_sea`, `land_version`.
- Older saves keep the land they were made with (land version 1, no sea), so nothing moves under their
  buildings. Saves now record the land version (`"land"`).
- **Shipyard** (Logistics tab, $800, new research **Shipbuilding** after *Feed for the cattle boats*):
  a 3x3 building on a shore, turned (R) to face water a ship can use. It takes only what it asks for,
  like a contract board: first **60 planks**, which it builds into a ship (20 s), then the goods the open
  sea contract still needs. Feed it with belts and chutes, inserters or by hand.
- **Ships** (`ShippingSystem`): one per shipyard. It loads from the shipyard's store (up to 250 items)
  and sails when full, 30 s after loading starts, or at once if it carries all the contract still needs.
  It finds a way **over real water** (sea, rivers, lakes; weighted A*, `find_route`) to the town's quay
  and sails it at 6 tiles/s; the buyer takes the cargo on arrival and the ship sails home. A shipyard
  on a lake that doesn't reach the sea gets "No way over water" in its card.
- **Saltmere** is now a town on the coast (about 260 tiles out, round the coast from the farm) with a
  **quay** facing the sea, placed by the game when its contract opens. *Ship's biscuit for Saltmere*
  (300 flour + 150 starch) is delivered by your ships to that quay. Kingsport has no quay any more and
  trains no longer hand cargo to ships.
- `ShipView` draws the hull taking shape on the slipway, the ship tied up alongside its shipyard, and
  ships sailing along their route, turned the way they're going. New looks for the shipyard (slipway,
  shed, crane) and quay (wharf, bollards, crane).
- Save format 28: land version and the new ships. Format 27 saves drop the old harbour ship and
  Kingsport's quay.
- 16 sea tests (382 total). The *Know-how* achievement now needs all 9 technologies.

## 2026-12-03 (night: contract deliveries by train)

- Contracts can now ship by **train** (`ContractDef.route = &"train"`). A train contract takes only what
  trains bring to its town's **goods yard**; it fills in the background like a truck contract.
- **Goods yard** (`BuildingDef.goods_yard`, `data/buildings/goods_yard.tres`): a 2x2 train station in a
  town, placed by the game (not on the toolbar, can't be removed). It comes with a **loop of track** round
  it, so a train can come in, stop and turn back (trains never reverse). Put it in a train's schedule
  like any station: while the train stands there, the buyer takes whatever the town's open train
  contract still needs from the wagons, about 20 items a second, and the train heads on when there's
  nothing more it wants, whatever its wait rule (`TrainSystem.yard_at`, `buyer_at`). Its schedule line
  reads "Leaves when unloaded".
- Towns get a terminal for each way their contracts ship (`TownSystem.routes_of`): a freight depot for
  trucks, a goods yard for trains, the second one near the first. Views find a town by
  `TownSystem.anchor_of` (depot, else yard). Stations with a 2x2 footprint find rail beside any of
  their tiles. Goods yards are named after their town and don't take a station number.
- New far town **Kingsport** (about 170 tiles out, a harbour town) and its train contract **Feed for the
  cattle boats**: 200 gluten feed and 100 starch, after Nothing goes to waste (which also opens
  Railways). Pays $3,000 and 120 RP, 80 corn, and Longer reach. Train contracts have a wagon icon on the
  contracts map. Pillar of the village now needs all 11 contracts.
- No save format change: the yard is placed when you load a save where Kingsport's contract is open.
- 9 new tests (366 total).

## 2026-12-02 (towns: contract destinations on the map)

- Blake: contract destinations should be places out on the map. **Towns** (`TownDef`, `data/towns/`):
  **Millbrook** (about 45 tiles out, buys flour) and **Ashford** (about 100 tiles out, buys starch).
  A town appears when one of its contracts opens: `TownSystem` places its freight depot on buildable land
  at its distance from the farm, in a direction picked from the world seed, and a toast says how far
  and which way. Cottages and the town's name are drawn around it (`TownView`); the map (M) marks it with
  a flag.
- Truck contracts name their town (`ContractDef.town`); a depot only takes goods for its own town's
  contract. Depots are named after their town ("Millbrook depot") in the truck stop's destination list.
- The freight depot is no longer something you build (`BuildingDef.player_built`): it's gone from the
  toolbar and the Roads research, and town depots can't be removed. Save format 26 drops depots built
  in the earlier build tonight and refunds their $200.
- 8 new tests (357 total).

## 2026-12-02 (night: contract deliveries by truck)

- Contracts now say how the goods must arrive (`ContractDef.route`): **local** (pockets or a contract
  board, as before) or **truck**. Truck contracts refuse hand and board deliveries.
- New **Freight depot** (Logistics tab, $200, unlocked by Roads and trucks): a truck stop where the
  buyer collects. Send trucks to it from a truck stop; what they unload goes to the open truck contract
  (`ContractSystem.target_for`), so a truck contract fills in the background while you work on a local
  one. Trucks headed for a depot load only what that contract still needs and put back anything else.
  No trucks can be based at a depot.
- Three new contracts: **Seed corn for the neighbours** (local, after First harvest), **Flour by the
  truckload** (truck, after Bran for the pigs) and **Starch for the paper mill** (truck, after The first
  wet mill and Bran for the pigs). Truck contracts show a truck icon on the contracts map.
- New farmer upgrade: **Bigger pockets** (+10 inventory slots each; seed corn and flour truckload give
  it). The inventory bar grows a row. Saves keep the extra slots (`Inventory.resize_slots`); no format
  change. Pillar of the village now needs all 10 contracts.
- 5 new tests (349 total).

## 2026-12-01 (night: playtest round 1)

- Blake's first playtest turned into a new roadmap milestone, M8 (in the design doc).
- The tutorial card steps aside (to the right of it) while the crafting panel is open.
- Inserters: the placement ghost now shows the arm resting at the pick-up side, as a placed inserter
  does (it used to show it mid-swing, which looked turned 90°). With an inserter in hand or under the
  cursor, an amber box marks where it takes from and a green arrow where it drops to.
- R with nothing in hand turns the 1-tile building under the cursor (inserters, belts…), within reach.
- Hold F over a belt with nothing in hand to pick its items up. Removing a building now puts what it
  held into your pockets: belt items, a machine's ingredients and products, a chest's contents, an
  inserter's hand (`World.deconstruct`). 4 new tests.
- Wildlife and defences: removed, then put back the same evening at Blake's word (animals, fences, gates
  and traps are fine sprinkled in; it just shouldn't be a defence game). Save format 22 reads saves from
  the short-lived no-wildlife build (format 21).
- Shaft power (M8): the hand mill no longer runs by itself (`power_use`). Hold **G** next to it to crank
  it, or build a **Water wheel** (Production tab, back to the water) and join it with **Drive shafts**.
  Wheels, shafts and powered machines that touch form a network (`PowerSystem`); a wheel gives 2, a hand
  mill uses 1, and too many machines share what there is (they slow down). Machines side by side don't
  drive each other. Rods turn and wheels spin while powered (`PowerView`); a turning arrow shows cranking.
  Building info says how a machine is powered. Tutorial: crank step and a new Water power step. 4 new tests.
- Moving items by hand (M8): a machine's panel shows its Ingredients and Products as slots, a chest's
  panel its Contents. Drag stacks between them and your inventory, or Shift+click a stack to send it
  across. Machines only take their recipe's ingredients. This replaces the "Put ingredients in" / "Take
  out" buttons (`Storage.move_into` / `move_out`). A machine waiting for power says "Stopped: needs
  turning". 1 new test.
- Early logistics without inserters (M8): every machine pushes its products onto a belt touching its
  front side (a pale notch marks it), and a new **Chute** (Logistics tab, from the start) drops items from
  the belt behind it into the building in front: only what that building takes (`PortSystem`).
  **Inserters** now need the new **Mechanical arms** research (after Co-product recovery), meant for
  final products. Tutorial: "Belts and chutes" replaces the inserter step. Know-how now needs 8
  technologies. 5 new tests.
- No scare turret (Blake): removed; Crop protection unlocks only the sprayer, and the Scarecrow achievement
  is now Pest control. Save format 23 drops any scare turrets.
- Second outputs: the hand mill, grinder and wet grinder send co-products (bran, fibre…) out of their
  **back** (tan notch) and the main product out of the front (`back_output`). With no belt at the back,
  co-products back up and stop the machine. 3 new tests.
- Irrigation trenches (M8): a **Trench** (Farming tab, from the start, walkable) dug from a river, lake or
  pond fills with water along connected trench tiles, up to 24 tiles from the water (`TrenchSystem`).
  Wet trenches slowly raise the moisture of fields within 2 tiles (up to 0.75; gentler than sprinklers,
  which come later with pipes). Hover a trench to see whether water reaches it. 4 new tests.
- Contracts map (M8): press **C**. Contracts are now a tree (`ContractDef.prerequisites`): finishing one
  opens others, and you pick which open one to work on; progress is kept if you switch. Hand items over
  right from the map (no building needed; the Contract board still works for belts and chutes). Some
  contracts give **farmer upgrades** (`upgrade`: longer reach, faster walking, crafting, gathering) and
  some open **research** (`ResearchDef.needs_contract`: Pipes after the bakery order, Wet milling after
  corn meal, Roads after the pig-feed bran, Railways after "Nothing goes to waste"). Save format 24; older
  saves load with their first N contracts done. Tutorial updated. 4 new tests.
- Money and research points (M8, Blake's design): contracts pay **money** and **research points (RP)**
  (`reward_money`, `reward_points`). Every building has a **price** (belt $2 … locomotive $600); placing it
  spends money and removing it refunds it in full. New games start with $250. A **Market stall** (Storage
  tab, $50) sells whatever it's given (by hand or belt + chute) at each item's `value`: the backup income.
  Research can be **bought with RP** (`ResearchDef.points`) or done with labs as before. Money and RP show
  top right; toolbar buttons show prices. Save format 25; older saves get the starting money plus what
  their finished contracts paid. 7 new tests.

## 2026-12-01 (evening session)

- Generated land (M3): every world now has a seed, and the ground is made from it chunk by chunk
  (32x32 tiles, generated the first time anything looks at it and cached, never stored). Each tile
  has a height, a ground type (grass, meadow, dry grass, rock) and its natural soil. Hills are
  hill-shaded; meadows sit in wet lowlands, dry grass on high or dry ground, rock outcrops on
  hilltops. Rock can be built on but not tilled. The start area (about 16 tiles round the origin)
  is always open, gentle ground. Lowlands are richer and wetter than hilltops.
- Each new game gets a random seed (shown in the debug corner); saves store it. Save format 10;
  format 9 saves load with seed 0. Hovering ground with the soil overlay on names the ground type.
- `Soil` (static noise) is replaced by `Terrain`, owned by the World. `tools/terrain_preview.gd`
  renders a map of any seed to a PNG. 11 new tests.
- Biomes, water and deposits (M3): six biomes (prairie, dry plains, forest, hills, wetlands, river
  valley) in regions hundreds of tiles across. Winding rivers with sandy banks, lakes in low ground,
  ponds and marsh in the wetlands. Ground types added: water, sand, forest floor, marsh. Lowlands and
  river valleys have richer, wetter soil; sand is poor.
- Deposits: trees (forests, a few lone trees), stone (hills and rock), clay (river banks, wetlands),
  defined as data in `data/deposits/` (`DepositDef`). Each tile holds a few logs or 50–300 stone/clay.
  Trees block building and tilling until chopped; nothing can be built or farmed on water.
- Gathering by hand: with nothing in hand, hold the left mouse button on trees, stone or clay and an
  item goes into your pockets every 0.5–0.8 game seconds (a ring shows progress). Drag to move on.
  Stops when the deposit is used up or pockets are full. Hovering a deposit shows what and how much.
- Save format 11 stores how much of each deposit was gathered (only that; the land comes from the
  seed). Format 10 saves migrate. `tools/screenshot.gd` captures the game for a seed. 10 new tests.
- Player character (M3): a farmer in a straw hat who walks with WASD / arrows (5.5 tiles/s) and
  the camera follows. Water and solid buildings block walking; belts and underpasses don't, and you
  can always walk out of something built on top of you. Right/middle drag still looks around; walking
  snaps the camera back. Hand actions (gather, harvest, hoe, plant) need the farmer within 9 tiles;
  a faint ring shows the reach while a hand tool is out. Building placement has no reach limit.
- Inventory: the pockets are now the farmer's 30-slot inventory.
- Hand crafting: E opens a panel of recipes marked `by_hand` in their data (saw planks, stone tools so
  far). Queuing takes the ingredients; crafts finish one by one at half a workbench's speed; cancel
  for a refund. A finished craft waits if the inventory is full.
- Save format 12 stores the farmer's position and craft queue; format 11 saves put them at the start.
  15 new tests.
- Minimap (M3): top right, about 250 tiles across, centred on the farmer: ground, water, forests,
  fields, buildings (in their colour), the farmer as an arrow and the on-screen area as a frame.
  M opens a big map (about 680 tiles across). Click or drag on either to look there; walking snaps
  back. It reuses the ground view's baked chunk textures and bakes missing ones a few per frame.
  3 new tests.
- M3 World complete.
- Fluids (M4): pipes, a storage tank (2x2), water pumps, pumps and sprinklers, in a new Fluids
  menu tab (sprinkler under Farming). Connected pipes and tanks form a network that holds one fluid at
  one shared level. Water pumps stand on a shore with their back to water and pump 60 water/s. Pumps
  move up to 200/s one way between two networks. Networks pass at most 1200/s, less when very long
  (half at 200 buildings), so long lines want pumps. Sprinklers use 4 water/s and keep fields within
  3 tiles moist (up to 85%). Pipes draw their joints to match their connections; fluid colour shows in
  pipes and tanks; pumps spin and sprinklers spray when working. Hover or click for level, flow in/out
  and throughput. Fluids are data (`data/fluids/`, `FluidDef`). Save format 13 stores each pipe's and
  tank's share. 12 new tests.
- The wet mill (M4): a new Wet mill tab with the steep tank (3x3), wet grinder, centrifuge (2x2 each)
  and dryer (2x3). Machines with pipe ports take fluid in at their back edge and pipe fluid out of their
  front edge (grey and blue stubs), with buffers of two crafts. Recipes can now have one fluid in and
  one fluid out (`FluidAmount`). Chain: steep corn (10 corn + 40 water -> 10 steeped corn + 20
  steepwater, 12 s); wet grind (5 steeped corn + 10 water -> 1 germ + 1 fiber + 30 mill starch);
  separate (30 mill starch -> 1 gluten + 20 starch slurry); dry starch (20 slurry -> 3 starch); dry
  gluten (2 gluten -> 1 gluten meal). New fluids: steepwater, mill starch, starch slurry. New items:
  steeped corn, germ, fiber, gluten, gluten meal, starch. A fluid product that can't be piped away
  stalls the machine. Contract 6: 30 starch and 5 gluten meal. Save format 14 stores machine fluid
  buffers. 9 new tests.
- Co-products (M4): every part of the kernel now has a use. Oil press: 4 germ -> 2 germ meal + 10 corn
  oil (fluid, piped out the front). Feed mixer: 2 fiber + 1 germ meal + 10 steepwater -> 4 corn gluten
  feed. Contract 7 asks for 40 corn gluten feed. A machine stopped because a product (item or fluid)
  can't get out shows a blinking red badge, and its card says a co-product is backing up. 4 new tests.
- Roads and trucks (M4): roads (Logistics 5) join up with dashed centre lines, and the farmer can walk
  on them. Truck stops (Logistics 6, 2x2, 12 slots) are storage that inserters fill and empty; they use
  the first road touching them. Click a stop to choose where its trucks deliver and to add (up to 6) or
  remove trucks. A truck loads at its home stop (12 items/s, 10 slots) until full, or until the stop has
  run dry for 2 s, takes the shortest road to the destination, unloads, and comes back. If the road is
  cut it waits and retries every second. Trucks don't block each other yet. Save format 15 stores
  trucks. 10 new tests.
- M4 Fluids and the wet mill complete.
- Rails (M5): a Rail tab with rail track. Rail tiles join their neighbours: opposite links draw as a
  straight with sleepers, links at right angles as a smooth quarter-circle curve, 3 or 4 links as a
  junction showing every way through, a dead end gets a red buffer stop. `RailSystem` finds routes on
  (tile, direction) so trains can never reverse on the spot (a loop lets them turn round). Hover a rail
  to see its shape. The farmer can walk over rails. 6 new tests.
- Locomotives and wagons (M5): put a Locomotive on rail (R to face it along the track), then Cargo
  wagons right behind it to couple them on. Each car is 2 tiles long and follows the track round curves.
  Click a train for its panel: cars, speed, wagon contents and Go / Stop. Running trains speed up to 7
  tiles/s, go straight on at junctions where they can, and stop at the end of the line or right behind
  another train. Inserters load and unload wagons (20 slots) while the train stands still. Right-click a
  train to remove it. Save format 16 stores trains. 8 new tests.
- Stations and schedules (M5): Train station (Rail tab) stands beside the track and is labelled
  "Station N" on the map. A train's panel now has a schedule: add stations from "Add station…", click a
  line's wait rule to cycle it (until full, until empty, until idle 5 s, for 5/10/30/60 s), ✕ to remove.
  With a schedule, Go makes the train route itself to each station in turn (never reversing), brake to
  stop with its locomotive's front at the station, wait, then go on. It reports when there's no way
  along the track, skips removed stations and waits behind other trains. Save format 17 stores
  schedules. 7 new tests.
- Block and chain signals (M5): Rail signal and Chain signal (Rail tab) stand beside the track and split
  it into blocks. A train may only pass a signal if the block beyond is empty (and then claims it); at a
  chain signal it also needs the block after the next signal on its way to be free, so it never stops
  inside a junction. Works for scheduled and free-running trains. Lamps show green or red; chain signals
  have a blue ring. Hovering a signal shows how many blocks the track is split into. 6 new tests.
- M5 Trains complete.
- Research and labs (M6): press T for the research panel. Six technologies, each with an item cost, lab
  time and unlocks: Pipes and pumps; Roads and trucks; Wet milling (needs Pipes); Co-product recovery
  (needs Wet milling); Railways (needs Roads); Rail signals (needs Railways). Everything from M0-M2 is
  available from the start; the later buildings and the wet-mill recipes are locked (greyed with a lock
  in the menu; picking one says what to research). Lab (Production tab, 2x2) takes only what the current
  research still needs (up to 10 of each), via inserters or "Hand over from inventory", and works
  through it; more labs finish faster; inserters can't take from labs. Progress is kept per technology.
  `ResearchDef` data in `data/research/`. Save format 18; older saves get everything researched.
  8 new tests.
- Threats (M6): pests, wildlife and contamination, scaled by a threat level (new games start at normal;
  difficulty settings come later; older saves load with threats off).
  Pests appear in crops, much more where one crop is planted all around (monoculture) and in summer,
  never in winter, and spread to neighbouring plants of the same crop. Infested plants grow at 30% speed
  and give half a harvest; harvesting clears them. Shown as crawling bugs and a sickly tint.
  Wildlife: once you have 16+ fields, boars and deer come from the nearest woods, eat up to 3 crops and
  go home; bigger farms get more visits (up to 6 animals at once).
  Contamination: steep tanks, wet grinders, centrifuges and feed mixers (data: `contamination_risk`) can
  get bacteria after a craft, likelier the longer since cleaning; a contaminated machine stops and shows
  a green bubbling badge until you click it and press Clean. Warnings pop up the first time each happens.
  Save format 19. 11 new tests.
- Defences (M6): a Defense tab. Fence and Gate (join up; the farmer walks through gates, animals don't; animals now find paths round fences and water and give
  up on crops they can't reach, so a fenced field is safe). Trap (catches an animal that steps on it,
  re-arms after 30 s). Scare turret (fires blanks at animals within 7 tiles; they run home). Sprayer
  (2 water/s through pipes; clears pests within 3 tiles and keeps them off). Sprayer and turret need the
  new Crop protection research (after Pipes); fence and trap are available from the start. 7 new tests.
- Difficulty settings (M6): Settings panel (F1, or the ⚙ Settings button under the map) with Off / Cozy /
  Normal / Harsh and separate switches for pests, wildlife and contamination. Turning anything off
  clears it at once. Saved with the game. 4 new tests.
- M6 Threats and research complete.
- Art pass, items (M7): every item has a flat vector icon instead of a coloured dot: corn cob, wheat ear,
  sacks (flour, meal), loaf, plank, log, rock, bricks, clay lump, tools, powder mounds (starch, gluten
  meal), kernels (steeped corn, germ), strands (bran, fibre), feed pellets and a gluten blob, set per item
  in data (`ItemDef.icon`, drawn by `ItemIcons`). Inventory, machines, inserter hands, chests, trucks and
  wagons draw them directly. Belt items stay one batched draw: the icons are drawn once into an atlas,
  copied to a mipmapped texture, and a small shader picks each item's cell. 1 new test.
- Sound and music (M7): all synthesized in code, no audio files (`SoundBoard`). Effects: place (a low
  thunk), remove, chop (logs), dig (stone, clay), pick (harvest), craft, research done (a rising chime),
  contract done (a little fanfare) and a warning buzz for red messages; rapid repeats are thinned out so
  dragging belts doesn't roar. Music: a calm 32-second loop of soft C-Am-F-G chord swells with a gentle
  pentatonic melody, rendered on a background thread at start (under a second). Settings has Effects
  and Music volume sliders, kept per computer in user://settings.cfg. 3 new tests.
- Main menu (M7): the game opens on a title screen over a live generated world: Continue (loads the
  quick-save; greyed out if there isn't one), New game (optional world seed: a number, or any word,
  which always gives the same land; blank is random; plus difficulty Relaxed/Normal/Harsh/Threats
  off), Settings and Quit. The world is paused behind it. Settings (F1) gained Main menu and Quit
  game buttons. Choices pass to the new game through `GameLaunch` and a scene reload. 2 new tests.
- Tutorial (M7): 14 steps over roughly the first half hour, shown in a card on the left: walk, till,
  plant, gather logs, hand-craft planks, harvest, build a contract board and deliver, build and feed a hand
  mill, place inserters, deliver flour, build a lab, then a closing card. Each step checks the world
  (`TutorialSystem`) and moves on by itself; steps already done are skipped. Defined as data
  (`data/tutorial/first_30_minutes.tres`, `TutorialStepDef`). Hide/Show and Skip on the card; a Tutorial
  tick box in New game; Restart tutorial in Settings. Save format 20 stores the step; older saves load
  with the tutorial off.
- Hand-feeding machines: a machine's panel has Put ingredients in from pockets (fills its input with the
  current recipe's ingredients) and Take out to pockets (its products; also empties chests). 8 new tests.
- Achievements (M7, Steam part pending): 13 achievements defined as data (`data/achievements/`,
  `AchievementDef`), checked once a second by `AchievementSystem` from shared `WorldStats` (the tutorial
  now uses it too). Unlocks belong to the player, not the save: kept in user://achievements.cfg and sent
  to Steam through `SteamBridge`, which talks to the GodotSteam extension only when it's installed and
  Steam is running (otherwise it does nothing). A toast and chime announce each one; Settings has an
  Achievements list. Saves now keep the harvest count (still format 20). 6 new tests.
- Export builds (M7): `export_presets.cfg` with Windows (x86_64, single .exe with the game packed in)
  and macOS (universal .app, ad-hoc signed, bundle id com.clubsandwich16.farmentationfactory), an app
  icon (`icon.svg`: wheat and a gear), version 0.1.0, ETC2/ASTC textures enabled for Apple Silicon,
  and `tools/export.sh` to build both into `build/`. Tests, tools and GUT are left out of exports.

## 2026-12-01

- Build mode: building bar at the bottom, number keys 1–4, ghost preview that turns red
  when blocked, R / Shift+R to rotate, click or drag to place, right-click to remove, Q / Esc to exit.
- Four placeholder buildings defined as data in `data/buildings/`: wooden chest (1x1),
  workbench (2x1), hand mill (2x2), kiln (2x2). No behaviour yet, just footprints.
- Sim: `BuildingDef`, `BuildingCatalog`, `Facing`, `BuildingGrid` (placement rules), `World`.
- 12 new unit tests for placement, rotation, removal and the building data.
- Fixed-tick simulation: `SimClock` turns frame time into 60 ticks per second whatever the frame
  rate, with pause and 0.5x–4x speed; `World.step()` runs registered `SimSystem`s in order.
  Space pauses, + / − change speed, game time and speed show top right. 10 new tests.
- Content as data: `ItemDef`, `RecipeDef` (inputs, outputs, time, category) and `GameData`
  (`data/game_data.tres`) replace the building-only catalog. 11 items and 5 recipes for tier 1;
  milling makes bran as a co-product. `GameData.problems()` checks the data, and a test runs it.
- Hover a building (outside build mode) to see what it can make; toolbar buttons have the same tooltip.
- Save and load: `SaveGame` writes the world as versioned JSON (`format: 1`) with a migration hook,
  checks a save fully before applying it, skips unknown or overlapping buildings with a warning,
  and refuses saves from newer builds. Cmd/Ctrl+S or F5 saves, Cmd/Ctrl+O or F9 loads. 12 new tests.
- M0 Foundations complete.
- Belts (M1): straight belts (key 5) carry items on two lanes at 1.875 tiles/s. Items are stored
  as gaps along each lane in whole units (256 per tile, 4 items per lane per tile), so a tick only
  touches the first gap that can still close. Consecutive belts facing the same way form one line;
  lines rebuild when belts change and keep their items. Scrolling chevrons, items drawn as coloured
  dots. Hold I over a belt to drop test items. 18 belt tests.
- Save format 2: items on belts are saved. Format 1 saves migrate automatically (3 new tests).
- Belt corners and joins: a belt fed from one side becomes a curve (items follow the arc and keep
  their lane); a belt running into the side of a straight belt side-loads onto the near lane;
  closed loops circulate. Lines hand items on downstream-first so belts stay packed across joins.
- Drag-to-build belts: dragging lays belts facing the drag direction and turns the corner
  belt when the drag changes direction, so an L-shaped drag builds a corner. 11 new tests.
- Underpasses (key 6): place two facing the same way up to 5 tiles apart and items travel
  underground between them, under anything built on top. Pairing comes from the layout
  (entrance, exit, entrance...), so saves need no change. The ghost shows whether you're placing
  an entrance or an exit and draws the tunnel it would make. 7 new tests.
- Chests now have 16 slots (`Inventory`: stacks by item stack size). Hover one to see its contents.
- Item source (key 7, testing aid): makes its chosen item from nothing and pushes it out its
  front, filling a belt on both lanes (or side-loading a crossing belt) or a chest. Click it to
  change the item.
- Save format 3: buildings save their setting and chest contents; format 2 saves migrate. 11 new tests.
- Inserters (key 8): take one item from the tile behind and put it on the tile in front, between
  belts and chests (machines next milestone). They only pick up when the drop side exists and has
  room, drop onto a belt's far lane, and the arm swings smoothly. Save format 4 stores what each arm
  holds and where it is mid-swing. 10 new tests.
- Splitters (key 9, 2 tiles wide): items from the two belts behind are shared between the two belts
  in front, lane by lane, alternating. If one output is missing or backed up everything goes to the
  other, so a splitter with one output belt is a merger (it alternates fairly between inputs). 5 new tests.
- Stress test (F8): 17 belt loops with 10,259 circulating items. Rendering rebuilt for it: items are
  drawn in one MultiMesh batch, belt chevrons are one mesh scrolled by a shader, belt beds batch as
  plain rectangles, and the ground is baked into one small texture per chunk. Debug readout shows
  sim ms/tick and item-drawing ms. A benchmark test guards the belt sim (10k items < 4 ms/tick;
  0.3 ms measured here).
- M1 Belts complete.
- Farm fields (M2): the hoe (H) tills ground into field tiles that track soil fertility and moisture,
  starting from the land's natural soil (smooth noise patches, deterministic). Moisture drifts back
  to the natural level; fertility holds until crops arrive. Fields and buildings can't overlap.
  O cycles a soil overlay (fertility / moisture) to find good land; hover a field to read its values.
  Save format 5 stores fields (format 4 migrates). 9 new tests.
- Crops (M2): wheat and corn as data (`data/crops/`). Plant with P on fields (one seed from your
  pockets), watch four growth stages, harvest ripe crops by clicking or dragging. Growth slows outside
  the crop's ideal moisture; yield rises with fertility; each harvest uses some fertility. You start
  with 12 wheat and 8 corn seeds; a pockets readout (bottom left) shows what you carry. Save format 6
  stores crops and pockets (format 5 saves get the starting seeds). 11 new tests.
- Seasons and day-night: a 4-minute day, 3-day seasons, starting on a spring morning. The world is
  tinted by time of day (HUD isn't). Crops grow 1.2x in summer, 0.7x in fall and rest in winter (set
  per crop); fields get wetter in spring and drier in summer. Top-right shows "Day 4 · Summer · 14:30".
  Worked out from the tick count, so no save change. 5 new tests.
- Machines run recipes (M2): hand mill (0.5x), grinder (new, 1.5x), oven (new, bakes bread), plus the
  workbench and kiln. A machine starts when it has all ingredients and room for all products. Inserters
  feed only the current recipe's ingredients (two crafts' worth) and take products out, choosing what
  the next building wants. Click a machine to change recipe. Progress bars and product swatches on
  machines; hover for status and contents. Save format 7 stores machine contents and progress. 10 new tests.
- Seed drills and harvesters (M2): stand at the end of a field row facing along it and send a cart up
  to 16 tiles and back. The drill plants its crop from seeds an inserter feeds it (click to switch
  crop); the harvester picks ripe crops into a 4-slot hopper and unloads out of its back onto a belt
  or into a chest or machine. Save format 8 stores cart trips. 6 new tests.
- HUD (M2): the build bar is now a building menu with tabs (Logistics, Production, Farming, Storage;
  Tab / Shift+Tab, keys 1–9 within a tab), buildings have a menu category in their data. Pockets show
  as an inventory bar of slots. Clicking a building opens a details panel on the right with live
  status, contents and progress, where you choose a machine's recipe, a source's item or a drill's crop.
- Contracts (M2): five delivery contracts as data (`data/contracts/`), done in order: wheat, flour,
  bran, corn meal, bread. The active one shows top centre. Deliver through a Contract board (fed by
  inserters; it only takes what's still needed) or hand items over from your pockets in its panel.
  Rewards go into your pockets. Save format 9 stores progress. 6 new tests.
- M2 Farm and first factory complete.

## 2026-11-30

- Project setup: Godot 4.7 project, folder layout, GUT tests, README.
- Endless tile grid with chunk lines and hover highlight.
- Camera: WASD/arrow pan, drag pan, zoom toward cursor, trackpad pinch and scroll.
