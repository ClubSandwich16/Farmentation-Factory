# Farmentation Factory — notes for Claude

A 2D farm-to-factory automation game (Factorio-style, clean vector look) for Steam,
built in **Godot 4.7** with typed **GDScript**. Owner: Blake (ClubSandwich16). Blake
reviews and plays each change on his Mac; he is a process engineer, not a
professional game developer, so explain game-dev concepts briefly when they matter.

The design and the roadmap live in a Claude Doc, which is the source of truth:
https://claude.ai/artifact/9eBCV1u9Tf5NMvLVHXe6Jb (doc id 45f9e9db-28d0-4538-b180-365bbe0b76d8).
Read it with the Claude Docs connector. Its Roadmap section is a checklist of
one-night tasks grouped by milestone (M0 … M7).

## Architecture rules

- **Simulation is separate from rendering.** `src/sim/` holds plain data and logic
  (`RefCounted`/`Resource`, no nodes, no drawing) driven by a fixed tick. `src/view/`
  holds nodes that read sim state and draw it. Never put game rules in a view.
- **Data-driven content.** Items, recipes, buildings and crops are defined as data
  (`.tres` resources under `data/`), not hard-coded in scripts.
- **Belts store items as distances along lane segments**, not as moving nodes.
  Rendering batches item sprites. No physics bodies for items.
- **Grid:** `TileGrid` in `src/sim/tile_grid.gd` (32 px tiles, 32-tile chunks).
  Tile coords are `Vector2i`; world coords are `Vector2`.
- **Saves are versioned** from the first save format; add a migration for any change.
- Art is flat 2D vector: simple shapes drawn in code or SVG sources, a limited palette,
  readable silhouettes. No photoreal textures, no copied assets from other games.

## Code style

- Typed GDScript everywhere (`var x: int`, `-> void`, `:=`). Tabs for indentation.
- `class_name` for reusable scripts; `snake_case` files; one main class per file.
- Doc comments (`##`) on classes and public functions.
- Keep scripts small; prefer composition over deep inheritance.

## Tests

- GUT 9.7 is in `addons/gut`. Unit tests go in `tests/unit/test_*.gd` and should
  cover simulation logic (grid, belts, recipes, fluids, saves).
- Run headless (Godot 4.7.2 Linux binary):
  `godot --headless --import` once, then `godot --headless -s addons/gut/gut_cmdln.gd`
- Also smoke-run the game: `godot --headless --quit-after 120` must print no errors.
- Commit the `.uid` files Godot generates next to scripts.

## Nightly workflow

1. Fix open review comments on earlier `nightly/*` branches first.
2. Otherwise take the first unchecked task in the doc's Roadmap.
3. Work on a branch `nightly/YYYY-MM-DD-short-task-name` off `main`.
4. Tests and the smoke run must pass. Small, reviewable commits.
5. Update `CHANGELOG.md` with a short entry, and write `REVIEW.md` at the repo root
   on the branch: what changed, how to try it in Godot (keys, what to look for),
   anything uncertain.
6. Push the branch. Never push to `main` directly; Blake merges.
