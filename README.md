# Farmentation Factory

A 2D farm-to-factory automation game: grow crops, then belt, pipe, truck and train
them through mills, fermenters and refineries. Built in Godot 4.7.

## Play the current build

1. Open Godot 4.7, choose **Import**, and pick this folder's `project.godot`.
2. Press **Play** (F5 / Cmd+B on Mac).

Controls so far:

| Action | Input |
| --- | --- |
| Walk (the camera follows) | W A S D or arrow keys |
| Look around | Right/middle-mouse drag or two-finger trackpad scroll (walk again to snap back) |
| Zoom | Mouse wheel or trackpad pinch (zooms toward the cursor) |
| Pick a building | Tab / Shift+Tab switches the menu tab (Logistics, Production, Farming, Wet mill, Refinery, Fermentation, Crush, Mills, Sugar, Potatoes, Animals & feed, Meat, Rendering, Dairy & eggs, Fluids, Rail, Defense, Storage), then 1–9 (0 for the tenth) or click |
| Rotate | R (Shift+R turns the other way); with nothing in hand, R turns the building under the cursor |
| Water fields early | Dig Trenches (Farming tab) from water to your fields; O shows the moisture rise |
| Crank a hand mill | Hold G while hovering it, standing right next to it; or power it with a Water wheel + Drive shafts (Production tab) |
| Belts in and out of machines | Machines put products on a belt at their front (the notch; R before placing). A Chute at the end of a belt feeds the machine it points into |
| Pick items off a belt | Hold F over it with nothing in hand (removing a belt or building also gives back its items) |
| Place | Left click, or hold and drag to place a row (belts follow the drag and turn corners) |
| Remove | Right click a building (right-drag still pans) |
| Hoe: till farm fields | H, then click or drag within reach (right-click a field to untill it) |
| Plant seeds on fields | P (again, or R, switches crop: wheat, corn, soybeans, canola, sunflowers, sugar beets, potatoes), then click or drag |
| Harvest ripe crops | Click or drag over them with nothing in hand |
| Gather trees, stone, clay | Hold the left button on them with nothing in hand (drag to move on); within reach of the farmer |
| Map | Minimap top right; M for the big map; click or drag on it to look there |
| Achievements | F1 → Achievements lists them; a toast and chime when you earn one |
| Tutorial | Card on the left at the start of a new game: Hide/Show, Skip; F1 → Restart tutorial |
| Feed a machine or chest by hand | Click it, then drag stacks between its slots and your inventory (Shift+click moves a whole stack) |
| Title screen | Shown at start: Continue, New game (seed + difficulty), Settings, Quit; F1 → Main menu to return |
| Settings (difficulty, volume, main menu, quit) | F1, or the ⚙ Settings button under the map |
| Money and research points | Shown top right. Contracts pay both; a Market stall (Storage tab) sells goods for money. Buildings cost money (refunded when removed) |
| Research | T: buy a technology with research points, or pick one and feed Labs (Production) the items it needs |
| Hand crafting | E opens the panel: click a recipe to craft 1, right-click for 5, click a queued craft to cancel |
| Soil overlay (off / fertility / moisture) | O |
| Animals and meat | Animals tab (after Livestock research): barns and coops take feed through a chute and water by pipe; the animal or product comes out the front, manure out the back. Click a barn to pick what it raises; belt live animals into a Packing plant (Meat tab) for beef, pork and chicken. After **Beef line** research, steers can go station by station instead (Meat tab): Stun and bleed station (blood piped out the front) → Hide puller → Evisceration table → Chill cooler (slow) → Fabrication room, joined by a belt and a chute each; co-products leave by the back. After **Pork line**, click the stun box, evisceration table, cooler and fabrication room to switch them to hogs, and put a Scalder-dehairer (water by pipe at the back) after the stun box; a Smokehouse (pork + a log) makes hams or bacon (click to pick) and a Sausage kitchen makes sausage from pork, fat trim and casings. After **Poultry line**, switch the stun box, scalder, evisceration table and fabrication room to broilers, and chill birds in an Immersion chiller (water by pipe at the back) between evisceration and cut-up. After **Rendering**, the leftovers become products (Rendering tab): a Rendering cooker (steam by pipe at the back; click to pick offal or fat trim and bone) puts greaves on a belt and tallow in a pipe at its front; a Crackling press turns greaves into meat and bone meal and more tallow; a Blood dryer takes blood at the back and steam on its right side; a Feather hydrolyzer (steam at the back) turns feathers or hog hair into feather meal. Tallow sells at the Liquids buyer. After **Dairy** research (Dairy tab), pipe a barn's milk into a Cream separator (skim out the front, cream out the left side), or into an HTST pasteurizer (steam on its right side); a Cheese vat turns pasteurized milk into cheese (belt) and whey (pipe), and a Butter churn turns cream into butter and buttermilk. After **Milk powders**, an Ultrafiltration skid splits whey into whey concentrate (front) and permeate (left side), and a Spray dryer (steam on its right side; click to pick) dries skim milk into milk powder or whey concentrate into whey protein, out the front on a belt. After **Egg products** (Dairy & eggs tab), chute the coop's eggs into an Egg washer-candler (water by pipe at the back): cartons of graded eggs come out the front, cracked eggs out the back. An Egg breaker (click to pick cracked or whole eggs) pipes liquid egg out the front and puts eggshells on a belt; an Egg pasteurizer heats liquid egg with steam on its right side, and the Spray dryer (click it, pick *Spray-dry liquid egg*) makes egg powder. Click a Chicken coop and pick *corn and shell grit* to feed the shells back: more eggs from the same corn. After **Feed mill** research (Animals & feed tab, keys 5–9), a Hammermill grinds corn into corn meal; a Batch mixer (click to pick cattle, hog or poultry mash; one chute per ingredient along its back) mixes meal with gluten feed, soybean meal or wheat; a Pellet mill (steam by pipe at the back) presses mash into hot pellets; a Pellet cooler and then a Pellet screener (click each to pick the species) turn them into feed, with the fines coming out the screener's back as mash to belt back to the pellet mill. Click a barn or coop and pick a *feed* recipe to raise more on pellets. After **Flour mill** research (Mills tab), pipe water into the back of a Tempering bin and chute wheat into its other back tile; tempered wheat goes by belt and chute into Break rolls, then a Plansifter (middlings out the front, bran out the back), then Reduction rolls, then a second Plansifter (click it, pick *Sift reduced stock*) for flour out the front and millfeed out the back. Click a Cattle barn and pick *millfeed* to feed it to the cows. After **Corn dry mill** research (Mills tab, keys 5–6), click a Tempering bin and pick *Temper corn*; a Degerminator puts tail stock out the front and through stock out the back; a Gravity table splits through stock into germ (front, for the Dryer and the oil line) and hominy feed (back); click a Plansifter and pick *Sift tail stock* for corn grits out the front and corn flour out the back, and click Reduction rolls and pick *Grind grits* for more corn flour. Click a Cattle barn and pick *hominy feed* to feed it to the cows |
| Dry-grind ethanol | After **Dry-grind ethanol** research (Fermentation tab, keys 6–9): chute corn meal (Grinder or Hammermill) into a Slurry tank with water piped into its back; click it and pick *backset* to pipe thin stillage into its right side as well. Click a Jet cooker and pick *Cook corn mash* (steam on its right side), then a Fermenter and pick *Ferment corn mash*. Pipe the column's whole stillage into a Decanter centrifuge: wet cake comes out the front on a belt, thin stillage out the front by pipe. A Stillage evaporator (steam on its right side) boils thin stillage into syrup; a Corn oil centrifuge pipes de-oiled syrup out the front and crude corn oil out the left side. Click a Dryer and pick *Dry wet cake with syrup* for distillers grains |
| Sugar beets | After **Sugar beets** research (Sugar tab; comes with 20 beets to plant with P): chute beets into a Beet washer-slicer with water piped into its back; cossettes come out the front. Chute them into a Diffuser with water at its back: raw juice leaves by pipe at the front, wet pulp by belt at the front. A Pulp press squeezes wet pulp into pressed pulp (belt) and press water (pipe); click the Diffuser and pick *with press water* to pipe it into the Diffuser's right side for more juice. A Pulp dryer (steam by pipe at the back) makes dried beet pulp; click a Cattle barn and pick *beet pulp* to feed it. Raw juice sells at a Liquids buyer for now |
| Beet sugar | After **Beet sugar** research (Sugar tab, keys 5–9): a Lime kiln burns 4 stone + 1 log into quicklime (belt, front) and CO2 (pipe, front). A Carbonation tank takes raw juice at its back, CO2 on its right side and quicklime by chute: thin juice by pipe and lime cake by belt, both at the front. A Juice evaporator (thin juice at the back, steam on the right) makes thick juice at the front and gives clean water out its left side. A Vacuum pan (thick juice at the back, steam on the right) makes massecuite; a Sugar centrifugal spins it into white sugar (belt) and molasses (pipe). Sell sugar and lime cake at a Market stall, molasses at a Liquids buyer, or click a Fermenter and pick *Ferment molasses* |
| Potatoes | After **Potatoes** research (Potatoes tab; comes with 20 potatoes to plant with P): chute potatoes into a Steam peeler with steam piped into its back; peeled potatoes come out the front on a belt and potato peel out the back (leave one back tile free for that belt). Chute the peeled potatoes into a Strip cutter with water at its back: potato strips by belt and cutting water by pipe, both at the front. Pipe the cutting water into a Starch cyclone: potato starch comes out the front on a belt, and clean water by pipe that you can run back to the cutter. Click a Pig barn and pick *potato peel* to feed it. Sell strips and starch at a Market stall, or fry the strips (next row) |
| Potato fries | After **Potato fries** research (Potatoes tab, keys 4–6): chute strips into a Blancher with steam piped into its back; blanched strips come out the front. Chute those into a Fryer with refined vegetable oil (or beef tallow: click the fryer and pick it) piped into its back; par-fried fries come out the front. Chute those into a Spiral freezer: frozen fries come out the front after 10 s, or after 3 s if you click it, pick *liquid CO2* and pipe liquid CO2 into its back. Sell frozen fries at a Market stall for now |
| Sell only surplus fluid | Put an Overflow valve (Fluids tab) between the pipe and a buyer: it opens above 80% full |
| Recipe browser and planner (what makes and uses anything; plan a rate per minute: machines, fields, inputs, byproducts; what it sells for, money each recipe adds per craft, and what a plan adds a minute at market prices) | B |
| Production stats (made / used per minute, last minute or 10 minutes) | L |
| Which machines are stopped, and why | X (or the ⚠ *N stopped* button under Settings): grouped by building and reason; Show jumps the camera to the next one and rings it (walk to come back) |
| Trucks | Build roads and truck stops (Logistics); click a stop to pick its destination and add trucks |
| Trains | Rail tab: lay rail, put a Locomotive on it (R to turn), Cargo wagons right behind; click the train, Go |
| Contracts | C opens the contracts map: pick a contract, hand items over from your inventory. Or feed a Contract board (Storage tab) with a belt and chute. Truck contracts: send trucks to the town's depot. Train contracts: put the town's goods yard in a train's schedule. Sea contracts: build a Shipyard (Logistics tab, after Shipbuilding research) on a shore facing water that reaches the sea, R to turn it toward the water; feed it planks to build its ship, then the goods; the ship sails them to the town's quay. Air contracts: build an Airstrip (Logistics tab, after Flight research) anywhere on open land; feed it planks and fiber to build its biplane, then the goods; planes fly them straight to the town's airfield (click a base to choose which town its planes serve). Later an Airport (after Airports research) keeps three big cargo planes, built one at a time from planks, fiber and bricks |
| Leave build mode / put the hoe away | Q or Esc |
| Pick up a building like this one (pipette) | Q over a building with nothing in hand: same building, same facing, same recipe or setting; place as usual |
| Copy and paste settings (recipe, source item, drill crop, plane town, truck destination) | Shift+right-click a building to copy; Shift+left-click or drag over others to paste. Hold Shift to see where it fits: green ring yes, red no. Recipes also paste across machines that share them (hand mill → grinder) |
| Copy a group of buildings (blueprint) | Ctrl+C (Cmd+C on Mac), then drag over them: you hold a copy with the same facings and settings. Click to build it (green fits, red doesn't), R / Shift+R to turn it, Q or Esc to put it away; Ctrl/Cmd+V picks the last one up again |
| Pause / resume | Space |
| Game speed | + / − (0.5x, 1x, 2x, 4x) |
| Drop test items on a belt | Hold I over a belt |
| Building details, recipe, source item, drill crop | Click a building with nothing in hand (Esc closes the panel) |
| Is this machine making money? | Hover it: the card shows what its recipe adds per craft and a minute at market prices |
| How long do my planes take? | Hover an airstrip or airport: flight time each way, items a minute flat out, and how long the rest of its air order will take. The contracts map (C) shows how many biplane or cargo-plane flights an air order needs |
| Belt stress test (10,000+ items) | F8 (fn+F8 on a Mac) |
| Quick save / quick load | Cmd+S / Cmd+O on Mac (Ctrl on Windows), or F5 / F9 |

## Build for Windows and Mac

Install Godot 4.7.2's export templates once (Editor → Manage Export Templates → Download), then
either use Project → Export (presets "Windows" and "macOS" are set up), or run:

```
tools/export.sh
```

It writes `build/FarmentationFactory-windows.zip` (one .exe, x86_64) and
`build/FarmentationFactory-mac.zip` (universal .app, Intel and Apple Silicon, ad-hoc signed).
The Mac build isn't notarized yet, so the first launch needs right-click → Open.

## Run the tests

```
godot --headless --import
godot --headless -s addons/gut/gut_cmdln.gd
```

Or in the editor: open the **GUT** panel at the bottom and press **Run All**.

## Layout

| Folder | What's in it |
| --- | --- |
| `src/sim/` | Game rules and data, no rendering |
| `src/view/` | Nodes that draw the simulation and handle input |
| `data/` | Game content as `.tres` resources: items, recipes, buildings, crops, contracts, towns, research, deposits |
| `scenes/` | Godot scenes |
| `tests/unit/` | GUT unit tests |
| `addons/gut/` | Test framework (third party, MIT) |
| `tools/` | Developer aids: `terrain_preview.gd` renders a seed's land to a PNG, `screenshot.gd` captures the game |

Design doc and roadmap: https://claude.ai/artifact/9eBCV1u9Tf5NMvLVHXe6Jb
