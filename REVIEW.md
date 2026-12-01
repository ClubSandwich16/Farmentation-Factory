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

**Your call**

- **Right-click to remove** (Factorio-style) shares the button with right-drag panning. If it
  feels fiddly, alternatives are a dedicated remove key (X) or holding right to sweep-remove.
- **The rotation carries over** when you switch buildings (rotate the mill east, pick the kiln,
  it's east too). Factorio does this; say if you'd rather each building start facing north.
- **Space to pause** is a common builder-game choice; Factorio doesn't pause by default. Easy to rebind.
- Nothing is saved yet: built things vanish when you quit (save/load is a later M0 task).
