# Changelog

## 2026-12-01

- Build mode: building bar at the bottom, number keys 1–4, ghost preview that turns red
  when blocked, R / Shift+R to rotate, click or drag to place, right-click to remove, Q / Esc to exit.
- Four placeholder buildings defined as data in `data/buildings/`: wooden chest (1x1),
  workbench (2x1), hand mill (2x2), kiln (2x2). No behaviour yet, just footprints.
- Sim: `BuildingDef`, `BuildingCatalog`, `Facing`, `BuildingGrid` (placement rules), `World`.
- 12 new unit tests for placement, rotation, removal and the building data.

## 2026-11-30

- Project setup: Godot 4.7 project, folder layout, GUT tests, README.
- Endless tile grid with chunk lines and hover highlight.
- Camera: WASD/arrow pan, drag pan, zoom toward cursor, trackpad pinch and scroll.
