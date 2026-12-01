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

**Your call**

- **Right-click to remove** (Factorio-style) shares the button with right-drag panning. If it
  feels fiddly, alternatives are a dedicated remove key (X) or holding right to sweep-remove.
- **The rotation carries over** when you switch buildings (rotate the mill east, pick the kiln,
  it's east too). Factorio does this; say if you'd rather each building start facing north.
- Nothing is saved yet: built things vanish when you quit (save/load is a later M0 task).
