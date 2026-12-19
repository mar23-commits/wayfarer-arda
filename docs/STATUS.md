# Status

## What exists (stage 1: test landscape of Bree-land)
- 4 x 4 km of Bree-land: baked height map with Bree-hill, the Great East Road, the Chetwood, fells at the rim.
- Terrain with levels of detail and streaming of the finest level; realistic CC0 ground textures
  blended by slope and a ground mask (Road, town, woodland).
- Grass that wraps round the camera, swaying in the wind.
- Trees made in code (oak, ash, Scots pine), CC0 bushes, ferns, stones and stumps.
- Sky with sun, moon, stars and clouds; real sun path by latitude and season; 30-minute day.
- Bree from outside: about 95 stone houses, the inn, the hedge and dike, West-gate and South-gate,
  chimney smoke, windows lit at night.
- Headless tests (`tests/run_tests.gd`).

- Graphics quality levels (F5), Medium by default.

## Stage 2 (moving and camera) and the realistic hero
- Hero controller: WASD relative to the camera, Shift sprint, Space jump, C/Ctrl sneak, wheel zoom
  to first person, Esc menu with quality, FOV, mouse sensitivity, full screen.
- The hero is a realistic MakeHuman person (`assets/people/hero.glb`, built by
  `tools/people/make_person.py` from `tools/people/specs/hero.json`) playing CMU motion capture:
  idle, walk, jog, run, crouched walk, jump.
- To rebuild a person: `blender -b --factory-startup --python tools/people/make_person.py -- spec.json out.glb`
  (needs MPFB2 and the MakeHuman system assets installed in Blender).
- Townsfolk of Bree: 12 different people (4 Men, 4 women in long dresses, 4 barefoot hobbits),
  made by `tools/people/build_townsfolk.sh` from `tools/people/make_townsfolk.py`. Half walk up and
  down the Road through the town (they wait if the hero is in the way); the rest stand by the inn,
  the gate lodge and house doors. Placed by `core/townsfolk_plan.gd`.
- Long hair and skirts swing on springs (bones added by make_person.py, springs set up in world/person.gd).
- Check a moving person: `godot --path . --script res://tools/motion_shot.gd -- res://assets/people/x.glb out.png speed seconds`.
- Open: more townsfolk and things for them to do, a cloak, better Bree houses (the inn's doors
  sit too high on the wall).

## Next
- Marcus is happy with the land (19 Dec). First build ran at 6 fps; second build adds quality levels.
- Marcus judges the look of stage 1.
- Stage 2: the hero controller and camera from the spec (section 8).
