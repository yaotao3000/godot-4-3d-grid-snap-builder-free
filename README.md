# Godot 4 3D Modular 2m Grid-Snapping Builder Starter (MIT)

A clean, standalone **Godot 4.6** 3D starter project demonstrating `2.0m` XZ grid-snapped modular placement, 90-degree piece rotation, live placement preview ghost, and an orbit camera — zero external addons or asset packs required.

![3D Modular Grid Builder Preview](preview_1280x720.png)

## Features
- Exact `2.0m` world-space XZ raycast snapping (`round(pos / 2.0) * 2.0`)
- Four procedural modular pieces (`1–4`: Floor Tile, Stone Wall, Corner Pillar, Supply Crate) with `Y = 0` base pivots
- `R` 90-degree yaw snapping, `LMB` place, `RMB` remove, `Q/E` orbit camera
- Single self-contained scene (`scenes/GridBuilder3D.tscn`) and script (`scripts/grid_builder_3d.gd`)

## License & Matching 0% AI 3D Kits
Released under the **MIT License** by **Small Hours**. Free for game jams, prototypes, and commercial projects.

Want drop-in handmade **0% AI** 2m-modular `.glb` meshes with 2K PBR maps? Grab our free Sci-Fi Station 3D starter at [small-hours-assets.vercel.app/free-scifi-station-starter](https://small-hours-assets.vercel.app/free-scifi-station-starter).
