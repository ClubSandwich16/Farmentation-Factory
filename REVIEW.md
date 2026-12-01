# Tonight's build — 2026-12-01

**What changed:** build mode. You can pick a building, see a ghost of it under the
mouse, rotate it, place it and remove it. The four buildings are placeholders (chest,
workbench, hand mill, kiln) with no machinery yet; they exist so build mode has
something to place. Belts arrive in M1.

**How to try it**

1. Pull `dev`, open the project in Godot and press Play.
2. Press **3** (or click *Hand mill* in the bar at the bottom). A ghost follows the mouse.
3. Press **R** a few times: the handle and the small arrow show which way it faces.
   **Shift+R** turns it back.
4. **Left click** to place. Hold and **drag** with the chest (**1**) to lay a row of them.
5. Move the ghost over something you've built: it turns **red** and won't place.
6. Press **Q** or **Esc** to put the building away, then hover a building (white outline)
   and **right click** it to remove it. Right-drag still pans the camera, so a click only
   removes if the mouse barely moves.

**Look for:** the workbench (**2**) is 2x1, so rotating it swaps it between lying flat and
standing up. Buildings snap to the grid and the ghost stays centred on the cursor.

**Under the hood:** placement rules live in the sim (`BuildingGrid`), buildings are data
(`data/buildings/*.tres`, listed in `catalog.tres`), and the view only asks the sim.
"Data definitions for items, recipes and buildings" is still its own roadmap task; tonight
added only the building part it needed.

## Also today: the fixed-tick simulation loop

The game now has a heartbeat. The simulation advances in fixed steps of 1/60 s
("ticks"), separate from how fast the screen redraws. A slow Mac and a fast PC
run the same number of ticks per game second, which matters once belts and
machines count things. Nothing uses ticks yet; belts will be the first.

**Try it:** watch the clock top right. Press **Space** to pause (it says PAUSED),
**+** and **−** to change speed (0.5x, 1x, 2x, 4x) and watch the clock speed up.
Building still works while paused, on purpose, so you can plan.

**Under the hood:** `SimClock` (sim) decides how many ticks to run each frame and
drops the backlog after a long hitch (over 8 ticks in one frame), so the game slows
down rather than freezing. `SimRunner` (view) calls `World.step()` that many times.

## Also today: items, recipes and building data

All content is now data in `data/`: 11 items (`data/items/`), 5 recipes
(`data/recipes/`) and the 4 buildings, tied together by `data/game_data.tres`. You can
open any `.tres` in Godot's Inspector and change numbers without touching code.
Buildings say which recipe *categories* they run (the hand mill does "milling"),
and each recipe has one category, so new machines can reuse recipes.

**Try it:** press **Q** to leave build mode and hover a placed building. A card lists
what it can make, e.g. *4 Wheat → 3 Flour + 1 Bran (2.0 s)*. The toolbar buttons
show the same as a tooltip. Machines don't run yet; that's "Machines that run recipes" in M2.

**Recipe numbers are placeholders.** Milling makes bran as a co-product (about 75%
flour), following the doc's co-product idea. You know real yields far better, so tweak freely.
`GameData.problems()` (run by the tests) catches broken data such as a recipe using an item
that isn't listed, or a category no building runs.

## Also today: save and load (M0 is done)

**Try it:** build a few things, press **Cmd+S** (or F5). A "Game saved" message appears
at the top. Remove or add some buildings, then press **Cmd+O** (or F9): the world snaps
back to the save, and the clock goes back too. There's one quick-save slot for now.
The file is readable JSON at
`~/Library/Application Support/Godot/app_userdata/Farmentation Factory/saves/quicksave.json`.

**Under the hood:** every save has `"format": 1`. When a later change alters the format,
the version goes up and a migration upgrades old saves on load (`SaveGame._migrate_step`).
A load checks the whole file before changing anything, so a damaged save never half-loads.
Buildings that no longer exist in the game data are skipped with a warning instead of failing.
Saves from a newer build are refused with a clear message. The camera position isn't saved.

**M0 Foundations is complete,** so this is a natural point to merge `dev` into `main` if you're happy.

## Also today: straight belts (first M1 task)

**Try it:** press **5** (Belt), press **R** until the ghost's chevron points the way you
want, then **click and drag** to lay a straight run. Press **Q**, then **hold I** over the
belt to drop test items (it cycles through all 11 items). The mouse's side of the belt
picks the lane. Watch them ride to the end and pile up four per lane per tile. Hover a belt to
see how many belts are in its line and how many items it carries. Pause with Space: everything freezes.

**What to look for:** items keep exact spacing when they bunch up, the two lanes stay
independent, and extending a belt that has items parked at its end lets them carry on.
Removing a belt splits the line, and the items that were on that one tile are lost.
Later they'll go back to your inventory once you have one.

Items drawn as plain coloured dots
until the art pass. Item movement updates 60 times a second; on a 120 Hz display it may
look a touch less smooth than the chevrons. Tell me if you notice it.

**Saves:** format 2 now stores items on belts. Format 1 saves (from earlier today) load
fine, as the first real test of the migration path.

## Also today: belt corners, side-loading and drag-to-build

**Try it:** with the belt selected (**5**), **click and drag** an L shape: the belts face
the way you drag and the corner turns by itself. Drag a closed square for a loop. Then
drag a short belt that runs *into the side* of another belt. Drop items with **I**
and watch:

- **Corners:** items follow the curve and keep their lane. The inside lane takes the tight turn.
- **Side-loading:** everything from the side belt merges onto the *near* lane of the belt it
  hits, both of its lanes onto that one lane, as in Factorio.
- **Loops:** items go round forever.
- Two belts pointing straight at each other don't connect.

Dragging decides the direction, so **R** only matters for single clicks. A belt fed
from *both* sides stays straight and takes both as side-loads.

## Also today: underpasses (M1)

**Try it:** press **6** (Underpass), click to place one facing east (R to turn), then move the
ghost east along the same row. Within 5 tiles the ghost flips to an *exit* (portal at the
back) and a green dashed line shows the tunnel. Click to place it, then run a belt into the
entrance and out of the exit, and build a belt straight across the gap: items go under it.
Yellow dashed lines show existing tunnels while an underpass is selected. Hover one to
see whether it's an entrance or exit.

**How pairing works:** along a row or column, underpasses facing the same way pair up in order:
entrance, exit, entrance, exit. An exit has to be within 5 tiles of its entrance; further and
it becomes a new entrance. An entrance without an exit is a dead end: items wait inside.
Underpasses place one per click (no dragging).

## Also today: chests and an item source (M1)

**Try it:** press **7** (Item source, purple), place it facing a belt, and the belt fills
up completely, both lanes. Click the source (with nothing selected) to cycle what it makes;
the dot on top shows the item. Point a source into a chest (**1**) and hover the chest:
it fills to 16 stacks (800 wheat). A source next to the *side* of a belt only fills
the near lane.


## Also today: inserters (M1)

**Try it:** press **8** (Inserter). The small arrow on its base points where it *drops*, and it
picks up from the tile behind. Put one between a belt and a chest, pointing at the chest,
and watch it grab items off the belt one by one. Turn another to point from the chest onto a
second belt: it unloads the chest onto the belt's **far** lane, as in Factorio. Hover an
inserter to see what it's holding.

**Behaviour:** about 1.2 items per second (0.42 s each way). It won't pick something up unless
the drop side is there and has room, so it never strands an item in its hand. Items that pass
while the arm is away keep going, so end the belt at the inserter if you want it to catch everything.

## Also today: splitters and mergers (M1)

**Try it:** press **9** (Splitter, 2 tiles wide with a yellow bar). Run one belt into
either half and put belts leading away from both halves: items alternate left/right and
keep their lane. To **merge**, feed belts into both halves and give it only one output belt:
the two inputs take turns. If an output backs up, the splitter sends everything to the other one.

**Not yet:** priority (prefer one output) and filters (send one item type one way). The doc
lists them with splitters; I'd add them as a later task once there's a UI to set them.

## Also today: the 10,000-item stress test (M1 is done)

**Try it:** press **F8** (fn+F8 on the Mac). 17 belt loops appear above the screen centre with
10,259 items circling. Zoom out to see them all, and watch the top-left readout: **FPS**,
**Sim ms/tick** and **Items drawn (ms)**.

**Measured here** (a cloud Linux box with *software* graphics, no GPU): the belt simulation
takes **0.3 ms per tick** for 10k items, and preparing the items for drawing takes **2–3.5 ms**
per frame. Both fit easily in the 16.7 ms a 60 FPS frame allows. I couldn't measure real FPS
here because there's no GPU, so **please check the FPS readout on your Mac.** If it's under
60 with the stress test on screen, tell me the numbers in the doc and I'll dig in.

**What changed to get there:** items are now one batched draw (a MultiMesh) instead of
two circles each; belt chevrons are drawn once into a single mesh and a shader slides them;
belt beds are plain rectangles that batch; and the grass is baked into one tiny texture per
32x32 chunk. Draw calls with the stress test fell from ~3,200 to ~400. Curved belts no longer
show chevrons, a small trade-off.

**M1 Belts is complete,** another good point to merge `dev` into `main`.

## Also today: field tiles with soil (first M2 task)

**Try it:** press **H** (or the Hoe button) and **drag** across the grass: it turns into tilled
brown fields (darker = wetter). Press **Q**, hover a field to see its **fertility** and
**moisture**. Press **O** to colour the whole map by fertility (green = rich, sandy = poor), again
for moisture (blue = wet), again to turn it off. With the overlay on, hovering plain grass shows
its soil too. **Right-click** a field to turn it back into grass. You can't build on fields.

**Numbers are first guesses:** natural fertility 20–95%, moisture 15–85%, in patches about
30–40 tiles across. Moisture slowly returns to the land's natural level; rain and irrigation will
push it around later. Fertility stays put until crops use it up (next task).

## Also today: planting, growth and harvest (M2)

**Try it:** till a few rows with **H**, then press **P** to pick up the planter (wheat first;
**P** or **R** again switches to corn). **Drag** across the fields to plant. Each tile uses one seed
from your **pockets** (bottom left, you start with 12 wheat and 8 corn). Hover a crop to see how
far along it is and its expected harvest. Speed the game up with **+** (4x) and watch the four
stages: sprout, young, maturing, ripe (wheat turns gold, corn shows a yellow cob). Then, with
nothing in hand, **click or drag over ripe crops** to harvest into your pockets.

**Tuning (placeholders):** wheat ripens in 60 s and corn in 90 s of game time, on purpose short
for testing until seasons exist. Harvest = base yield (wheat 4, corn 3) × (0.5 + fertility),
reduced if the soil is too dry or wet for the crop. Each harvest takes 5% (wheat) / 8% (corn)
fertility out of the tile. You know real agronomy far better, so these are yours to set
in the crop `.tres` files.

## Also today: seasons and day-night (M2)

**Try it:** the top-right now reads like *Day 1 · Spring · 08:00*. Press **+** to 4x and watch:
around 19:00 the world takes a warm dusk tint, then goes blue and darker for the night (the
HUD stays readable), and brightens again around 06:00. A day is 4 minutes of game time
(1 minute at 4x); each season lasts 3 days.

**What seasons do:** crops grow 1.2x faster in summer, 0.7x in fall and **not at all in winter**,
so plant in spring. Fields drift wetter in spring and drier in summer (hover a field to see
moisture change). Night is only visual for now.

## Also today: machines that run recipes (M2)

**Try it, a small bakery line:** item source (wheat) → belt → inserter → **Grinder** →
inserter → **Oven** → inserter → chest. Grinder and Oven are in the Production tab. Inserters point *into* the next
building (arrow on the base). Speed up with **+**, then hover the grinder, oven and chest. Bread
piles up in the chest. Each machine shows a little swatch of what it makes and a green
progress bar while working. **Click a machine** (nothing in hand) to switch recipe, e.g.
grinder from wheat to corn.

**The co-product puzzle shows up already:** the grinder makes bran alongside flour. The oven
doesn't want bran, so it builds up in the grinder until its output is full, and then the grinder
stops. Add a second inserter from the grinder to a chest to carry bran away. That's the
"backed-up co-products stall the line" idea from the design doc.

## Also today: seed drills and harvesters (M2)

**Try it:** till a row (H), then from the end of the build bar place a **Seed drill** (green)
on the grass at one end of the row, **facing along it** (R). Feed it wheat seeds: a chest with
wheat and an inserter pointing into the drill (or an item source set to wheat). A little cart
drives up the row planting, and comes back. Place a **Harvester** (orange) at the end of
another row the same way, with a belt or chest **behind** it. When crops ripen its cart drives out,
collects them and they come out onto the belt. Speed up with + to watch a full cycle.
Click a seed drill to switch it between wheat and corn.

**Simplified on purpose:** carts work one straight row each (up to 16 tiles, stopping at the
first non-field tile) and don't need fuel or animals yet. The doc mentions carts "pulled along
rows" and later tractors, so feed and paths can come in a later pass.

## Also today: the HUD (M2)

**Building menu:** the bottom bar now has tabs: **Logistics, Production, Farming, Storage**.
Press **Tab** (Shift+Tab back) or click a tab; keys **1–9** pick within the tab. Hoe and Plant sit at
the right. **Note: the number keys changed**, e.g. Belt is now Logistics → 1, Grinder is Production → 2.

**Inventory bar:** your pockets (bottom left) are now 20 slots with a colour and count each.

**Details panel:** click any building with nothing in hand. A panel on the right shows what it's
doing live (progress bar, status, input/output contents). For machines, pick the **recipe** there;
for item sources, the **item**; for seed drills, the **crop**. Esc or ✕ closes it. (This replaces
"click to cycle".)

## Also today: the first contract board (M2 is done)

**Try it:** the top centre now shows the active contract, e.g. *Contract 1/5: First harvest ·
Wheat 0/20*. Build a **Contract board** (Storage tab), click it, and press **Hand over from
pockets** once you've harvested enough wheat, or run a belt and inserter into it. Finishing
one pops up a message and puts the reward (more seeds) in your pockets, then the next appears:
flour, bran (a use for that co-product!), corn meal, then bread. The board only accepts what the
contract still needs, so it never clogs.

The five contracts and rewards are placeholders in `data/contracts/`. A good place for your own
story and numbers.

**M2 Farm and first factory is complete.** You can now go seed → field → harvester → belt →
grinder → oven → contract. A good point to merge `dev` into `main`.

**Your call**

- **Right-click to remove** (Factorio-style) shares the button with right-drag panning. If it
  feels fiddly, alternatives are a dedicated remove key (X) or holding right to sweep-remove.
- **The rotation carries over** when you switch buildings (rotate the mill east, pick the kiln,
  it's east too). Factorio does this; say if you'd rather each building start facing north.
- **Co-products jam by design** right now (strict). The doc's open question "strict or forgiving" decides whether early machines should get a void/trash option.
- **Day and season lengths** (4-minute days, 3-day seasons, a 48-minute year) are short so you can see them change. Longer for the real game? The doc says "a short in-game year".
- **Pockets are a stand-in** for the player inventory (M3) and the inventory bar (M2 HUD task). Fine for now?
- **Fields block buildings** (and the other way round). Factorio has nothing similar; say if you'd rather allow e.g. belts across fields.
- **The item source is a testing tool.** I'd hide it from the normal build bar before the demo (a debug/creative menu instead). OK?
- **Underpass pairing is automatic** from the layout. Factorio lets you flip an underpass between entrance and exit by hand. Say if you want that; it would need a save-format bump.
- **Drag sets belt direction** (Factorio-style). If you'd rather R always win, that's a one-line change.
- **Space to pause** is a common builder-game choice; Factorio doesn't pause by default. Easy to rebind.
- **No autosave yet,** and quitting doesn't ask to save. Should it autosave every few minutes, or on quit?
- **Saves are JSON text** for now, easy to read and debug. Once belts hold thousands of items, I'd switch to compressed binary behind the same format version.
