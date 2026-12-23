# Wayfarer: Arda — working rules

The full design is in `docs/SPEC.md`. It is the source of truth for what Marcus wants. Read it
before big steps. Where this file and the spec differ, this file wins (it records later decisions).

## Decisions that override the spec
- **Engine: Godot 4.7, GDScript, Forward+ renderer, Windows desktop build** (Marcus, 19 Dec 2026).
  Not three.js, not a browser game, not a PWA. Releases are Windows builds on GitHub Releases.
- Repo: `mar23-commits/wayfarer-arda`. The old browser game stays live for phones; this game is PC only.
- See `docs/DECISIONS.md` for the rest (region size, interiors, day length, sound effects...).

## How to work with Marcus
1. Whenever you are unsure about anything, ask Marcus before building it, with clear options and a
   recommended option first. For big changes, ask in one or two rounds, then summarise the plan.
2. A fix applies everywhere: fix every case of that kind, as a rule plus a test.
3. Build in stages; each stage playable and sent to Marcus to try.
4. Save often. Keep `docs/STATUS.md` and `docs/DECISIONS.md` current at the end of every session.
5. Answer in the language of the message (English or Danish).
6. Only assets we may use: CC0 first, CC-BY with a line in `ATTRIBUTION.md`. Never another game's
   art (no ripped Skyrim/Witcher meshes), never film imagery, never quote Tolkien.

## Layout
- `core/` game rules and world data, **no nodes or scene access**: testable headless.
- `world/` nodes that build and draw the world from `core/`.
- `shaders/` terrain, grass, leaves, sky.
- `world/data/` baked data. After changing `core/terrain_height.gd` or `core/world_layout.gd`, run
  `godot --headless --path . --script res://tools/bake_world.gd` and commit the result.
- `tests/run_tests.gd`: `godot --headless --path . --script res://tests/run_tests.gd` must pass.
- `assets/` CC0 textures and models (credits in `ATTRIBUTION.md`).

## Commands
- Import (refresh class cache): `godot --headless --path . --import`
- Tests: `godot --headless --path . --script res://tests/run_tests.gd`
- Windows build: `godot --headless --path . --export-release "Windows Desktop" build/windows/WayfarerArda.exe`
  then the people pack: `godot --headless --path . --export-pack "Windows People" build/windows/WayfarerArda-people.pck`
  (the game ships in three files: the exe, the main pck, the people pck; zip each with -9, each under 500 MiB)
- Screenshot for checking the look: `godot --path . -- --shot=out.png --hour=10 --at=x,z --look=x,z --height=2 [--lite]`
