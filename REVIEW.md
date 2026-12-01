# Extra session — 2026-12-01 evening

You asked me to run the nightly routine and keep going. Everything is on `dev`;
each task was pushed on its own once tests (181) and the smoke run passed.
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

- **Hand gathering is a stand-in** until the player character (next task) walks over and
  works. Fine to keep "hold the mouse" as the way to gather, or should it need the character
  to stand next to it?
- **Amounts are placeholders**: a tree gives 3–6 logs, stone and clay tiles 50–300. Factorio
  ore patches hold far more; I kept them small because there's no miner building yet.
- **Trees block building.** Rock and stone/clay deposits don't (later quarries and clay pits
  will sit on them). Say if you'd rather stone also block.
- **Map look:** tiles are flat colour blocks with shading; it reads well zoomed out and a bit
  blocky zoomed in. The art pass (M7) can smooth the edges between ground types.
- **Every launch is a new world.** Until the main menu (M7) there's no "new game" screen;
  quick-load brings back your saved world.
