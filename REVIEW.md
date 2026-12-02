# Extra session — 2026-12-01 evening

You asked me to run the nightly routine and keep going. Everything is on `dev`;
each task was pushed on its own once the tests and the smoke run passed.
The notes from this morning's build are in git history (`git log REVIEW.md`).

## 1. Generated land from a seed (M3)

**What changed:** the world is no longer endless flat grass. Every new game picks a
random **world seed** (top-left debug corner: *World seed 363936*) and the land is
generated from it in 32x32 chunks as you look around: rolling hills with hill shading,
rocky hilltops, meadows in the low spots. The same seed always gives the same land,
so a save only stores the seed.

**Try it:** press Play, then zoom out (mouse wheel) and pan around with WASD. Press
Play again: a different world. Quick-save (Cmd+S), quit, Play, quick-load (Cmd+O): the
land comes back exactly, with your buildings on it.

**Rules:** you can build on rock but not till it. The area around where you start
(about 16 tiles) is always open, gentle ground, so the first farm is never awkward.
Lowlands have richer, wetter soil than hilltops (press **O** to see it).

## 2. Biomes, water and resource deposits (M3)

**What changed:** the land now has six biomes in big regions: **prairie**, **dry plains**
(dry grass and sandy dunes), **forest**, **hills** (rock and stone), **wetlands** (marsh and
ponds) and **river valleys**. Rivers wind across the map with sandy banks; lakes fill low
ground. And there are resources on the ground:

- **Trees** in forests (and a few lone ones): 3–6 logs each.
- **Stone** on the hills: 60–300 per tile.
- **Clay** in river banks and wetlands: 50–250 per tile.

**Try it:**

1. Zoom out and pan until you find a forest (dark green) and a river.
2. Zoom in and hover a tree, stone or clay patch: a card says what it is, which biome,
   and how much is left.
3. With nothing in hand (Q), **hold the left mouse button** on it. A white ring fills and
   an item drops into your pockets each time (logs ~0.6 s, stone 0.8 s, clay 0.5 s of game
   time). Keep holding to chop the whole tree; it shrinks and then disappears. **Drag** to
   move on to the next one.
4. Try to build on a tree or on water: the ghost goes red. Chop the trees and you can build.

Logs, stone and clay already have recipes (workbench: planks; kiln: bricks), so you can
feed them in. The hand crafting that uses them properly comes with the player character.

**Your call**

- **Amounts are placeholders**: a tree gives 3–6 logs, stone and clay tiles 50–300. Factorio
  ore patches hold far more; I kept them small because there's no miner building yet.
- **Trees block building.** Rock and stone/clay deposits don't (later quarries and clay pits
  will sit on them). Say if you'd rather stone also block.
- **Map look:** tiles are flat colour blocks with shading; it reads well zoomed out and a bit
  blocky zoomed in. The art pass (M7) can smooth the edges between ground types.
- **Every launch is a new world.** Until the main menu (M7) there's no "new game" screen;
  quick-load brings back your saved world.

## 3. The farmer: walking, inventory and hand crafting (M3)

**What changed:** there's a farmer in a straw hat. **WASD / arrow keys now walk the farmer**
instead of sliding the camera, and the camera follows them (Factorio-style). Right- or
middle-drag (or two fingers on the trackpad) still looks around; as soon as you walk, the
camera glides back.

- **Walls:** water and buildings block the farmer; belts and underpasses can be walked over.
  If you build something on top of yourself you can always walk out.
- **Reach:** gathering, harvesting, the hoe and planting work within **9 tiles** of the
  farmer. A faint white ring shows the reach while a hand tool is out. Building placement
  has *no* reach limit (yet), so you can still build anywhere on screen.
- **Inventory:** the pockets are now a 30-slot inventory (bottom left).
- **Hand crafting:** press **E**. Click *Saw planks* to make 2 planks from 1 log (right-click
  makes 5). The ingredients leave your inventory straight away; crafts finish one by one
  (a progress bar shows) at half a workbench's speed. Click a queued craft to cancel and get
  the ingredients back.

**Try it:** walk west or east until you find trees, hold the mouse on one to chop a few logs,
press **E** and saw them into planks. Chop with the farmer too far away and a message
says to walk closer.

**Your call**

- **WASD changed meaning** (walk, not pan). It's how Factorio does it, but it's a big feel
  change, so say if you'd rather keep a free camera with a "follow farmer" toggle.
- **The farmer moves on game time**, so pausing (Space) freezes them and 4x speed makes them
  run 4x. Simplest and keeps saves exact; walking could use real time instead.
- **Only two hand recipes** (planks, stone tools) because buildings are still free to place.
  The big next question for the economy: **should buildings cost items** (crafted by hand or
  at a workbench, like Factorio)? That would make wood, stone and clay matter right away.
  I didn't add it without asking since it changes how every test world is built.
- **Reach of 9 tiles** for hand work, none for building. Factorio uses about 10 for both.

## 4. Minimap (M3 is done)

**Try it:** the map sits top right and follows the farmer: rivers, lakes, forests (dark),
hills (grey), your fields (brown) and buildings (their colour). The white frame is what's
on screen; the yellow arrow is the farmer. Press **M** for a big map; click or drag on it to
look at that spot (walk to snap back). New land fills in over a few frames when you first
open the big map.

**M3 World is complete,** so this is a good point to merge `dev` into `main`.

**Your call**

- The map only shows land the game has generated around you; there's no fog of war or
  "explored" memory. Factorio shows only what you've explored. Want that?

## 5. Pipes, pumps and tanks (first M4 task)

**What changed:** fluids. A new **Fluids** tab has the *Water pump*, *Pipe*, *Pump* and
*Storage tank*; the *Sprinkler* is under Farming.

**Try it, a watered field:**

1. Walk to a lake or river (the minimap helps; M for the big map).
2. Fluids → **Water pump**. Press **R** until its arrow points *away* from the water and put it
   on the shore with the water right behind it (the ghost is red anywhere else).
3. Drag a line of **Pipes** from its front. They join up by themselves and turn blue as water
   flows in. Put a **Storage tank** (2x2) on the line and watch the blue disc grow as it fills.
4. Till a patch of field near the end of the pipe, then Farming → **Sprinkler** at the end of
   the pipe. The ghost shows the 7x7 area it waters. When water arrives it sprays, and hovering
   the fields shows their moisture climbing (to 85% at most).
5. Hover or click any pipe: level, flow in and out per second, and how much the network can pass.

**How fluids work (simplified from Factorio 2.0):** everything connected is one network with one
level, like linked tanks. Water pumps add 60/s. A **Pump** (1x1, arrow = direction) moves up to
200/s from the network behind it to the one in front, never backwards, so it's how you push water
up a long line or keep a tank from draining back. A network passes at most 1,200/s and less as it
gets longer (half at 200 pipes), the reason to put pumps on long lines. Removing a pipe loses the
water in it; joining a full and an empty line evens them out.

**Your call**

- **Fluid numbers are placeholders** (pump 60/s, tank 2,500, sprinkler 4/s). They'll need
  tuning once the wet mill uses water by the tonne. You'll know real steep-water rates.
- **No pipes under things yet** (Factorio's pipe-to-ground). Worth adding with the wet mill so
  pipes can cross belts. Say if you want it soon.
- **One fluid per network.** There's only water so far; when two fluids could meet, should the
  game refuse the connection (Factorio) or let the bigger one win (what it does now)?

## 6. The wet mill: steep tank, wet grinder, centrifuge, dryer (M4)

**What changed:** a **Wet mill** tab with four machines that use pipes. Each has two pipe stubs:
**grey at the back = fluid in, blue at the front = fluid out**; pipes only join at those edges.
Items still go in and out with inserters as before.

| Machine | Recipe (placeholder numbers) |
| --- | --- |
| Steep tank (3x3) | 10 corn + 40 water → 10 steeped corn + 20 steepwater, 12 s |
| Wet grinder (2x2) | 5 steeped corn + 10 water → 1 germ + 1 fiber + 30 mill starch, 4 s |
| Centrifuge (2x2) | 30 mill starch → 1 gluten + 20 starch slurry, 3 s |
| Dryer (2x3) | 20 starch slurry → 3 starch, 3 s · or 2 gluten → 1 gluten meal, 2 s |

So 10 corn ends up as about 6 starch, 1 gluten (meal after drying), 1 germ, 1 fiber and
steepwater, roughly the shares a real mill gets. You'll know the real numbers; they're all in
`data/recipes/*.tres`.

**Try it:** water pump → pipe → steep tank (back). Pipe the steep tank's front into a storage
tank for the steepwater. Feed corn with an inserter, take steeped corn out with another into the
wet grinder (water piped into its back too). Pipe the wet grinder's front straight into the
centrifuge's back, the centrifuge's front into the dryer's back. Starch comes out of the dryer.
Hover any machine: it shows its fluid buffers and says if a pipe is missing or full.

**Co-products bite:** if the steepwater has nowhere to go, the steep tank stops after two crafts.
Same for mill starch. Germ and fiber pile up in the wet grinder's output until an inserter takes
them. Using them (oil press, gluten feed) is the next task.

There's a 6th contract, *The first wet mill*: 30 starch and 5 gluten meal.

**Your call**

- **No heat or power:** the dryer just dries. Real dryers burn gas; the roadmap has no power
  system. Should the dryer need fuel (logs, later gas), or keep it simple?
- **Steeping takes 12 s,** not 30-40 hours. Fine for a game, or slower steeps that need more tanks?

## 7. Co-products: nothing goes to waste (M4)

**What changed:** the wet mill's by-products now have somewhere to go, like a real mill:

- **Oil press** (Wet mill tab): 4 germ → 2 germ meal + 10 **corn oil**, piped out of the front.
- **Feed mixer**: 2 fiber + 1 germ meal + 10 steepwater (piped into the back) → 4 **corn gluten
  feed**. That's where steepwater goes.
- A **red badge** blinks on any machine stopped because a product can't get out (full output, or a
  fluid with no pipe), so a co-product jam is easy to spot. Its card says so too.
- Contract 7, *Nothing goes to waste*, wants 40 corn gluten feed.

**Try it:** run a steep tank with nothing on its front and watch the badge appear after two
crafts; pipe its steepwater into a feed mixer's back and it clears.

**Your call**

- **Corn oil has no use yet** besides storing it in a tank. A refinery (tier 4) or a contract
  that takes fluids from a tank could buy it. Which do you prefer?
- **Strict co-products** (the open question in the doc): I kept them strict, and gave each one a
  use instead of a trash bin. Still want a void option for early game?

## 8. Roads and trucks with routes (M4 is done)

**What changed:** **Road** (Logistics 5) and **Truck stop** (Logistics 6). Roads join up as you
drag them (with dashed centre lines) and you can walk on them.

**Try it:**

1. Put down two truck stops some way apart and drag a road between them so it touches both.
2. Fill the first stop: a chest of corn and an inserter pointing into it, or an item source.
3. **Click the first stop.** Under *Trucks from here deliver to*, pick *Stop 2*, then press
   **Add a truck**. A red truck loads up, drives the road (on the right-hand side), unloads at
   Stop 2 and comes back. Click either stop to see what each truck is doing.
4. Take things out of Stop 2 with an inserter onto a belt and you have a full delivery line.
5. Remove a road tile while a truck is out: it waits, and carries on once you put the road back.

**Rules (placeholders):** trucks carry 10 slots and move 12 items a second at stops. A truck leaves
when it's full, or when the stop has had nothing more to give for 2 s. Up to 6 trucks per stop.

**M4 Fluids and the wet mill is complete,** another good point to merge `dev` into `main`.

**Your call**

- **No traffic yet:** trucks drive through each other. Proper traffic (queueing, junction rules)
  is a chunk of work; is it worth it before trains, which need the same ideas for signals?
- **No fuel:** the doc says trucks use fuel. Want them to need fuel (logs, later ethanol)?
- **Routes are A↔B.** A truck serves one home stop and one destination. Multi-stop schedules
  could come with train stations (M5), sharing the same schedule screen.

## 9. Rails, curves and junctions (first M5 task)

**What changed:** a **Rail** tab. Drag rail like belts or roads; it joins up with the rail next
to it. Turn a corner and it draws a smooth curve; branch off and you get a junction; a dead end
gets a red buffer stop. Hover a rail to see *Straight / Curve / Junction / End of the line*.
Trains (next task) will route along it without ever reversing on the spot, so a loop or a
turning circle is how a train turns round, as on a real railway.

**Your call**

- **Curves are tight** (a quarter circle inside one tile), so track stays on the grid like belts.
  Factorio uses big curves and diagonal track. Tight curves are much simpler to build and to
  run trains on; big curves would look grander. Happy with tight?
- **Rail can't cross a road** yet (one building per tile). A level crossing piece can come with
  trains or later.

## 10. Locomotives and wagons (M5)

**Try it:**

1. Lay a loop of rail (a rectangle is easiest).
2. Rail tab → **Locomotive**. Press **R** until it points along the track and click: it covers two
   tiles, from the click backwards.
3. Rail tab → **Cargo wagon**, and click the rail tile right behind the locomotive: it couples on.
   Add another.
4. Click the train (nothing in hand) and press **Go**. It speeds up and runs round the loop; the
   cars bend through the corners. **Stop** brakes it.
5. While it's stopped, put a chest and an inserter beside the track pointing at a wagon: the
   inserter loads it. Point an inserter away from a wagon to unload it.

A train runs straight on at junctions and stops at a dead end or behind another train. Trains
can't reverse, so give them loops. Right-click a train to remove it.

**Next** is stations and schedules, so trains run between stops and wait there to load and unload;
then signals so several trains can share track safely.

**Your call**

- **Cars are 2 tiles long** (Factorio's are about 7). Short cars suit tight curves and small
  bases; longer would look more like real trains. Fine?
- **Removing a train removes all of it** (and its cargo). Uncoupling single cars could come later.

## 11. Stations and schedules (M5)

**Try it, a shuttle:**

1. Build a loop of rail. Put two **Train stations** (Rail tab) beside it, apart from each other.
   They show *Station 1*, *Station 2* above them.
2. Put a locomotive and a wagon on the loop, click the train, and under **Schedule** pick
   *Station 1* then *Station 2* from *Add station…*.
3. Click each line's wait button to choose: Station 1 *until full*, Station 2 *until empty*.
4. Press **Go**. The train drives to Station 1 and brakes so the **locomotive's front stops
   beside the station**; the wagons line up behind it. Put inserters at the wagon to load (a chest
   of corn → inserter → wagon). When full it goes to Station 2, where inserters pointing out of the
   wagon unload it, and round it goes. ▶ in the panel shows where it's headed.

If the track to the next station is cut, the panel says *No way along the track* and it tries again
each second. A removed station is skipped.

**Your call**

- **Stations stop the locomotive's front** beside the sign, like Factorio. Working out where the
  wagons will be takes a moment; a painted platform showing wagon spots would help. Want that?
- **Station names are numbers** (Station 1, 2…, in build order). Renaming stations would need a
  text box; worth it now?

## 12. Block and chain signals (M5 is done)

**What changed:** **Rail signal** and **Chain signal** in the Rail tab. Put one beside the track
(like a station) and it splits the track into **blocks**. The rule is one train per block: a train
stops at a red signal until the block beyond is empty. Lamps are green or red; chain signals have a
blue ring.

**Try it:** build a big loop, put four rail signals round it (one per side), and put two trains on
it with Go. They follow each other round, each waiting at a red signal when the one ahead is too
close. Without the signals, the back one just stops behind the front one.

**Chain signals** are for junctions: a chain signal only lets a train in if it could also get out
past the next signal. Put chain signals on the way *into* a junction and plain signals on the way
*out*, and trains never park across a crossing and block the others, the classic Factorio rule.

**M5 Trains is complete.** Good time to merge `dev` into `main`.

**Your call**

- **Signals work in both directions** (Factorio's are one-way, placed on the right of the track).
  Two-way is easier for one-track loops; one-way allows double track with passing. Want one-way?
- **Trains stop dead at red signals** rather than braking smoothly toward them (they brake
  smoothly at stations). Easy to smooth later.
- **Deadlocks are possible** when blocks are laid out so two trains each wait for the other (e.g.
  a cross-track joining two halves of a loop into one block). That's realistic train-game
  behaviour, but a "deadlock" warning in the train panel could help.

## 13. Research tree and labs (first M6 task)

**What changed:** the newer systems now have to be researched. A new game starts with everything
up to the first factory (belts, inserters, mills, ovens, fields, farm carts, contracts); the rest is
a small tech tree. Press **T**:

| Technology | Costs (placeholder) | Unlocks |
| --- | --- | --- |
| Pipes and pumps | 20 planks, 20 bread | water pump, pipe, pump, tank, sprinkler |
| Roads and trucks | 20 bricks, 20 planks | road, truck stop |
| Wet milling (after Pipes) | 30 corn meal, 20 bricks, 10 stone tools | steep tank, wet grinder, centrifuge, dryer |
| Co-product recovery (after Wet milling) | 20 starch, 10 gluten meal | oil press, feed mixer |
| Railways (after Roads) | 40 bricks, 40 planks, 20 stone tools | rail, locomotive, wagon, station |
| Rail signals (after Railways) | 20 starch, 30 bricks | rail and chain signals |

**Try it:** press T, click **Research** on *Pipes and pumps*. Build a **Lab** (Production tab) and
put planks and bread in it: an inserter from a chest, or click the lab and *Hand over from
inventory*. The lab only takes what's still needed. When it's done a message pops up and the
Fluids tab buttons light up. Locked buttons show a padlock; pressing one says what to research.

**Your saves are safe:** games saved before research get every technology done.

**Your call**

- **Costs use everyday products** (planks, bread, bricks, starch) instead of Factorio-style
  "science packs". It keeps the tree tied to the farm and mill. Do you want dedicated research
  items (e.g. "lab samples" crafted from several products) instead?
- **The tree is small** and only gates what exists. It will grow with tiers 4 and 5.

## 14. Pests, wildlife and contamination (M6)

**What changed:** nature pushes back, in proportion to what you build.

- **Pests:** a big block of one crop in summer will get pests: crawling bugs and a yellowed tint.
  Infested plants grow at a third of the speed and give half a harvest, and pests creep to
  neighbouring plants of the same crop. Harvesting clears them. **Mixing crops** (rows of corn and
  wheat) makes pests much rarer; winter kills them off.
- **Wildlife:** past about 16 fields, boars and deer come out of the nearest woods, walk to your
  fields, eat up to three plants each, and leave. More fields, more visits.
- **Contamination:** steep tanks (most), wet grinders, centrifuges and feed mixers can catch
  bacteria after a craft, more likely the longer since they were cleaned. A contaminated machine
  stops and shows a **green bubbling badge**; click it and press **Clean**.

**Try it:** plant a 6x6 block of corn and run at 4x speed into summer (watch the date top right).
Pests appear and spread. Plant a big farm near a forest and wait for visitors.

New games start with threats at *normal*; **your old saves load with threats off**. Fences, traps,
sprayers and turrets are the next task, then a difficulty setting (including off).

**Your call** (this answers the doc's open question on how grim): right now threats are a
**nuisance that costs output, never a shutdown of everything**: pests halve harvests, animals eat a
few plants, a contaminated machine stops until a click. Want it harsher (e.g. contamination spreading
along pipes, pests destroying crops) or gentler?

## 15. Fences, traps, sprayers and turrets (M6)

**What changed:** a **Defense** tab.

- **Fence** and **Gate** join up with their neighbours. Animals now walk *round* fences and water; if they can't
  reach any crop they give up and go home, so a fully fenced field is safe. Leave a gap and they'll
  find it.
- **Trap**: catches the animal that steps on it (the jaws snap shut), re-arms after 30 s. Put them
  on the way in from the woods, or in a fence gap.
- **Scare turret** (research *Crop protection*): fires blanks (a yellow flash) at any animal within 7
  tiles, which turns tail and runs home.
- **Sprayer** (research *Crop protection*): pipe water to it; while it has water (a green ring
  pulses out) it clears pests within 3 tiles and keeps new ones away. Its ghost shows its reach.

**Try it:** fence round a field and watch a boar give up; leave a one-tile gap with a trap in it.

**Your call**

- **Turrets are non-lethal** (blanks), in keeping with "light combat". Want real turrets later
  for bigger creatures near polluted land, as the doc says?
- **Gate:** the farmer is blocked by fences like any building, so there's a **Gate** piece: you walk
  through it, animals don't. Put one in each fence to get to your fields.

## 16. Difficulty settings, including threats off (M6 is done)

**Try it:** press **F1** (or *⚙ Settings* under the map). Pick **Off / Cozy / Normal / Harsh**, or
untick pests, wildlife or contamination one at a time. Turning something off clears it straight away
(pests vanish, animals go, contaminated machines come clean). The choice is saved with the game.

**M6 Threats and research is complete.** Next is M7, the Steam demo: art pass, sound, main menu,
tutorial, GodotSteam and export builds. The main menu task will move difficulty into new-game options.

## 17. Art pass: item icons (first M7 task)

**What changed:** items are no longer coloured dots. Each has a small flat icon in its own colour:
a **corn cob**, a **wheat ear**, **sacks** of flour and meal, a **loaf**, **planks**, a **log**, a
**rock**, **bricks**, a **lump of clay**, **tools**, white **starch** and golden **gluten meal**
mounds, **kernels** (steeped corn, germ), **strands** (bran, fibre), **feed pellets** and a
**gluten** blob. They show everywhere: on belts, in the inventory, in machine corners, in
inserter hands, on trucks and wagons.

**Try it:** run a belt of mixed items and zoom in and out; open the inventory (bottom left).

**About the buildings:** every building already got its own drawn look as it was added, so this
pass went to items, which needed it most. **Tell me which buildings look weakest to you** and I'll
redo those (the doc comments are the place).

**Your call**

- Belts still look the same at every zoom; a zoomed-out view could hide items for speed and
  clarity (Factorio keeps them). Fine as is?

## 18. Sound effects and music (M7)

**What changed:** the game makes noise now, all **synthesized in code** (no recorded or downloaded
sounds, so nothing to license):

- **Effects:** a soft thunk when you place something, a pop when you remove it, a chop for logs, a
  dull dig for stone and clay, a pluck when you harvest by hand, a two-note blip when a craft
  finishes, a rising chime when research completes, a short fanfare for a finished contract, and a low
  buzz with red warning messages.
- **Music:** a calm loop of slow chord swells with a gentle pentatonic melody on top. It starts a
  second or so after the game opens.
- **Settings (F1):** *Effects* and *Music* volume sliders. They're remembered on your Mac, not in saves.

**I couldn't listen to it** (no speakers here), so I checked the waveforms by numbers only: lengths,
levels, no clipping, and a loop that starts and ends in silence. **Please give it a listen** and tell
me which sounds are annoying, too loud or wrong.

**Your call**

- Synthesized sound is a placeholder style. For the Steam demo, real recorded/produced sounds
  (bought sound packs or a composer) would sound much better. Want me to keep improving synth sound,
  or plan for real audio?
- No machine hum or belt clatter yet: the doc says they matter for feel. They need care so a big
  factory isn't a wall of noise.

## 19. Main menu and new-game options (M7)

**What changed:** pressing Play now opens a **title screen** over a freshly generated world
(paused, as a backdrop):

- **Continue** loads your quick-save (greyed out if you have none).
- **New game** asks for an optional **world seed** and a **difficulty**. The seed can be a number or
  any word: "prairie" always makes the same land, so you can share a good map with a friend. Blank
  means random.
- **Settings** opens the usual settings panel; **Quit** quits.

In game, **F1** settings now has **Main menu** and **Quit game** buttons. They don't save for you
(the tooltip says so): Cmd+S first.

**Try it:** Play → New game → type `corn` → Normal → Start. Note the land, then F1 → Main menu → New
game → `corn` again: same land.

**Your call**

- There's no autosave or "save before leaving?" prompt yet, and only the one quick-save slot.
  Proper save slots (named saves, autosave every few minutes) would fit well before the Steam cloud
  saves task. Want that added to the roadmap?

## 20. Tutorial for the first 30 minutes (M7)

**What changed:** a new game shows a **tutorial card** on the left. It walks through 14 steps and
moves on by itself as soon as each one is done (it watches the game, so there's nothing to click):

1. Walk · 2. Till 12 tiles · 3. Plant 12 wheat · 4. Gather 6 logs · 5. Hand-craft planks ·
6. Harvest 20 wheat · 7. Build a contract board · 8. Deliver the first contract · 9. Build a hand
mill · 10. Feed it by hand (3 flour) · 11. Place 2 inserters · 12. Deliver 30 flour · 13. Build a
lab · 14. "You're on your own" (Done closes it).

The card has **Hide** (collapse to one line) and **Skip tutorial**. New game has a **Tutorial** tick
box (on by default); **F1 → Restart tutorial** starts it again. Saves remember the step; your existing
quick-save loads with the tutorial off.

**New to make the tutorial work: hand-feeding.** Until now there was no way to put wheat into a mill
except with inserters. A machine's panel now has **Put ingredients in from pockets** and **Take out to
pockets**; chests get **Take out to pockets** too. (Factorio lets you do this, and it makes the very
first mill much friendlier.)

**Try it:** Play → New game → Start, and follow the card. Timing check: does it take about 30
minutes, and is any step confusing or too slow? Step 12 (30 flour = 40 wheat) needs a second harvest.

**Your call**

- The steps and wording live in `data/tutorial/first_30_minutes.tres` (open it in the Godot
  inspector to edit text without code). Tell me any step to cut, add or reword.
- No arrows pointing at buttons or tiles yet; the card is text only. Highlights would help new
  players a lot but take more work. Worth a follow-up task?

## 21. Achievements, ready for Steam (M7, half done)

**What changed:** 13 achievements, e.g. *Green thumb* (first harvest), *Open for business* (first
contract), *Hands off* (10 inserters), *Conveyor king* (500 belts), *Know-how* (every technology),
*All aboard* (a train station). When you earn one, a toast and the research chime announce it.
**F1 → Achievements** lists them all (earned ones ticked). They're kept on your Mac
(`achievements.cfg` next to the settings), not in the save, like Steam does it.

**Try it:** New game, plant and harvest a few wheat: *Green thumb* pops up. F1 → Achievements.

**Why I didn't tick the roadmap line:** the Steam half needs things only you can do:

1. **Steamworks app:** your App ID, and the 13 achievements entered in the Steamworks partner site
   with the same API names (they're the `id`s in `data/achievements/achievements.tres`, e.g.
   `green_thumb`). Icons too (I can draw them in the game's style when you're ready).
2. **GodotSteam:** the GDExtension plugin (from the Godot Asset Library or GitHub) goes in
   `addons/godotsteam`, plus a `steam_appid.txt` with your App ID for testing. The code is already
   wired: `SteamBridge` uses it when present and stays silent when not, so nothing breaks before then.
3. **Cloud saves:** easiest is Steam **Auto-Cloud** (no code): in Steamworks → Cloud, set the root to
   the game's user folder and sync `saves/*.json` and `*.cfg`. On a Mac that's
   `~/Library/Application Support/Godot/app_userdata/Farmentation Factory/`.

Once you have an App ID, tell me and I'll install GodotSteam and finish this off.

**Your call:** an old save with research migrated as "all done" will award *Know-how* on load. I think
that's fine for now (only your test saves are affected).

## 22. Windows and Mac export builds (M7)

**What changed:** the project can now be built into real games you can hand to someone:

- **Windows:** one `FarmentationFactory.exe` (64-bit) with everything inside, zipped (37 MB).
- **Mac:** `Farmentation Factory.app`, universal (Intel and Apple Silicon), zipped (59 MB).
- An **app icon** (a wheat stalk and a gear over a field) and version **0.1.0**.

I've sent you both zips in this chat. I also checked that the packed game starts and runs without
errors (by loading the exported game data into Godot here).

**Try it on your Mac:** unzip `FarmentationFactory-mac.zip`, then **right-click the app → Open**
(it's signed ad hoc, not by an Apple developer account, so macOS warns the first time). To build them
yourself: Godot → Project → Export, or `tools/export.sh` in a terminal.

**Your call / later:**

- **Notarizing** the Mac build (so it opens with a double-click) needs an Apple Developer account
  ($99/year). Steam doesn't require it for Steam downloads, but it's smoother. Want to set that up?
- Windows will show a SmartScreen warning for unsigned apps; Steam builds avoid most of that.
- The Windows .exe uses Godot's default icon (changing it from Linux needs an extra tool); the window
  and taskbar icon in game are ours. I can sort that later.
