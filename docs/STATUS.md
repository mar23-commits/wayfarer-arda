# Status

## What exists (stage 1: test landscape of Bree-land)
- 4 x 4 km of Bree-land: baked height map with Bree-hill, the Great East Road, the Chetwood, fells at the rim.
- Terrain with levels of detail and streaming of the finest level; realistic CC0 ground textures
  blended by slope and a ground mask (Road, town, woodland).
- Grass that wraps round the camera, swaying in the wind.
- Trees made in code (oak, ash, Scots pine), CC0 bushes, ferns, stones and stumps.
- Sky with sun, moon, stars and clouds; real sun path by latitude and season; 30-minute day.
- Bree from outside: about 125 stone houses, the inn, the hedge and dike, West-gate and South-gate,
  chimney smoke, windows lit at night.
- Bree from Marcus's plan (24 Dec): `docs/town_plans/` holds his sketches and text; `tools/plans/plan_to_gd.py`
  turns a plan's SVG into data (`core/bree_sketch.gd`), and `core/town_plan.gd` lays the town out from it
  (houses, sheds, walls, beds, trees, ricks). `world/bree.gd` builds it a quarter at a time
  (`_quarters`), each with a plain mesh for far off. The dike is about 810 x 860 m (was 500 x 400), the
  hill 100 m high, the streets cut into it level (`TerrainHeight._terraces`, `_footings`, `lay_street`).
  Bake after a change: `tools/bake_world.gd -- --only=-330,-460,640,520` (half a minute; the mask 3 more).
  Found while measuring: campfires a kilometre off drew their lights' shadows (24 of 35 million triangles
  by the Pony), and people were drawn at any distance; both stop near by now (`Fire`, `Person.SEEN_WITHIN`).
  Tests `test_bree_is_a_town_not_houses_in_a_field`, `test_bree_houses_stand_on_level_ground`,
  `test_bree_is_light_to_draw`. Run the tests side by side with `PART=1/4` to `4/4`.
- Staddle, Combe and Archet from the plans (24 Dec): `core/village_plan.gd` lays them out from
  `core/*_sketch.gd`, using `TownPlan`'s walls, orchards, beds and ricks. To change their size or
  fullness, edit `scale`, `gap` and `hole_gap` in `VillagePlan.VILLAGES`, then bake
  (`--only=-400,-1010,1760,520`) and import. The lanes join each other, the Road and the Greenway
  (`LINKS`). Land: `TerrainHeight._combe_dale`, `_brook_bed`, `_lanes`; water, bridge and mill-wheel:
  `world/village_water.gd`, `world/mill_wheel.gd`; people: `core/day_plan.gd`. Tests
  `test_villages_of_bree_land`, `test_village_lanes_and_combes_brook`, `test_staddle_has_hobbit_holes`.
  Marcus (24 Dec): they look good.
- Hobbiton, Bywater and Michel Delving from the plans (24 Dec): also in `VillagePlan` (`SHIRE`, `origin` = the plan's point at
  `centre`; `_shire_places` the named buildings; `story_ground` the tale's own ground). `ShirePlan` takes its holes and cottages
  from there. All bridges come from `VillagePlan.bridges()`; stand on them with `stand_height`. The Water, the Hill, the Pool's
  bank and the scarp over Michel Delving are in `core/terrain_height.gd`. To see a plan from above: `tools/plan_dump.gd`, then
  `tools/plan_map.py`.
- Buckland from the plan (24 Dec): village `bucklebury` in `VillagePlan`, with `squeeze` (narrower west to east than north to
  south). `HIGH_HAY_OFF` moved the Hay 200 m east and the Old Forest with it. Buck Hill: `TerrainHeight.buck_hill`. Brandy Hall:
  `ShirePlan.hole_layout` (`BRANDY_WINDOWS`). Test `test_buckland_from_the_plan`.
- Rivendell from the plan (24 Dec): `core/rivendell_plan.gd` (in the house's own frame), built by `world/rivendell.gd` (`_build_wings`,
  merged by material), its beds and trees by `world/bree.gd`, its folk by `DayPlan` (`rivendell` in `TOWNS`, elf_1 to 3 in other
  colours), their talk in `TalkBook.ELF_TALKS`. Land: `RivendellPlan.shelf`, `widening`, `TerrainHeight._valley_path`. The great hall
  and its porch stay as they were: the Council, the feast and the Company's leaving are set by its frame. Test
  `test_rivendell_from_the_plan`. All eight plans are now built.
- Between the towns (24 Dec): `core/farm_plan.gd`: `LONE` (ten farms, hay barns, a shepherd's and a charcoal-burner's hut, the
  Bridge Inn, the lodge at the Hay Gate) and `HAMLETS` (lanes, plots, sheds and fields for Frogmorton, Stock, Bamfurlong and
  Tuckborough round their old cottages). Built by `world/bree.gd`, lived in by `DayPlan.places()` (= `TOWNS` + `FarmPlan.lived_in()`).
  Buckland's gate and the High Hay's north end: `FarmPlan.HAY_NORTH_*`, built by `WestLand._build_hay_north`. After moving any of
  them: `tools/bake_world.gd -- --farms`, then `tools/bake_days.gd`.
  The Bridge Inn is gone while the Shire is held (`Bree.set_bridge_inn`). Test `test_farms_between_the_towns`.
- Animals of the towns (24 Dec): `DayPlan._animals` sets out hens, dogs, cats, pigs, goats, ducks, donkeys, crows, robins and
  hedgehogs by the homes and sheep and cows in the pastures (baked with the days), each with the ground it may walk over;
  `world/town_life.gd` makes them only near the hero; `world/farm_animal.gd` moves them. Test `test_animals_of_the_towns`.
- One body for every small animal: `world/creature_model.gd` (`SHAPES`: where the neck and legs are). Models without bones walk, hop,
  run and bend their necks in `shaders/farm_animal.gdshader`; new ones are made with `tools/creatures/make_smooth.py`. By eye:
  `tools/creature_shot.gd` (stands them in a row, any gait).
- Small wild beasts (24 Dec): hares, foxes, wild goats, badgers, otters, squirrels, hedgehogs. `Quarry.small_in(cell)` says what lives
  where (the same every game), `world/herds.gd` makes them near the hero at their hours. Hares, goats and foxes can be hunted, coneys
  and goat cooked, hides and pelts sold to Tam. Test `test_the_small_beasts`.
- Birds (24 Dec): `core/bird_life.gd` (which kinds, where, hour, month, and the path of each flight), `world/birds.gd` (four flights in
  the sky at most, one draw per kind; crows, robins, ducks and swans on the ground and water that fly up), `world/bird_mesh.gd`,
  `shaders/bird.gdshader`. By eye: `tools/bird_shot.gd`, or `BIRDS=1` with `tools/land_shot.gd`. Tests `test_the_birds_of_the_land`,
  `test_birds_fly_up_and_settle`.
- Yards, lamps and children (24 Dec): `DayPlan._dress_yards` (things: `WorkThings.HOUSEHOLD`; lamps lit in `LAMP_HOURS`),
  `DayPlan._children` (play, dinner, something to watch, home before dark), four bodies in `assets/people/children.json` made from
  `tools/people/specs/child_*.json` (written by `tools/people/make_children.py`), talk in `TalkBook.CHILD_TALKS`. A child is not a foe and has no part in fights.
  Tests `test_yards_and_lamps`, `test_the_children_play`.
- Living towns (24 Dec): `core/day_plan.gd` gives everyone in Bree-land a home, a trade and a day, sets out
  stalls, benches, anvils and tubs, and lays every walk (`core/town_ground.gd`); `tools/bake_days.gd` writes
  `world/data/days_<town>.bin` (bake again after changing a town's plan or the land; half a minute).
  `world/town_life.gd` plays it, `world/work_moves.gd` makes the moves, `world/work_things.gd` the tools and
  stalls, `world/inn_guests.gd` seats the evening's guests in the Pony. How many of each trade: `trades` in
  `DayPlan._bree` and `_village`. A new town needs only a dictionary like theirs and its name in `TOWNS`.
  By eye: `tools/work_shot.gd` (the moves), `FOLK=1` with `tools/land_shot.gd`, `tools/days_map.py` (the walks).
  Tests `test_work_moves`, `test_a_day_in_every_town`, `test_the_day_is_lived`.
- Houses (23 Dec): `world/bree.gd` builds every settlement's houses (`_walls`, `_gable_roof`,
  `_cut_ridge`, `_dress`). Pictures: `HOUSES=1` with `tools/land_shot.gd`. Test
  `test_houses_are_of_stone_and_oak`.
- Hedges: `Hedge.grow` (`world/hedge.gd`, `shaders/hedge.gdshader`) for every hedge. Test `test_hedges_are_solid`.
- Cloaks, skirts and long hair settle at once after a jump and hang with the body in backward steps
  (`Person._settle_cloth`). Still open: an elbow can show through the cloak at a run.
- Trees: `TreeFactory.grow` (limbs and leaf sprays by kind and age, `HABIT`), `build` draws it near or far;
  `LeafAtlas` paints the sprays; `Scatter.age_at` picks ages. Test `test_no_leaf_floats_beside_its_tree`.
- Forest floor: `shaders/terrain.gdshader` (leaves, moss), ferns in `GrassField` (the grass shader with
  `FERNS`), bushes `TreeFactory.bush`. A new scanned model needs `tools/bake_light_models.gd`. Test
  `test_the_woodland_floor`.
- Drawing the woods: `Flora.update_tiles` and `_draw_trees`. Test `test_woods_are_light_to_draw`; measure with
  `TREES=1` and `tools/land_shot.gd` (view `deep 900,-700 870,-740 1.7 11`).
- Headless tests (`tests/run_tests.gd`).

- Graphics quality levels (F5), Medium by default.
- Natural people (25 Dec): `world/steady.gd` (steady stance and gait), `tools/people/cloak_drape.py` and `cloak_weights.py` (run both after
  building new people), `world/work_moves.gd`. Tests `test_everyone_stands_and_goes_steadily`, `test_loads_and_talk_look_natural`, `test_skirts_clear_the_legs`.
- Your own hero (25 Dec): `world/creator.gd` is the page (new tale, and "Your hero" in the menu), `core/hero_shape.gd` every
  choice and slider, `world/hero_look.gd` puts a look on the model, `world/hero_stage.gd` the view. The look is in the save ("look");
  a save without one keeps the hero as he was. After a change to `hero.glb`, `heroine.glb` or `assets/people/pieces`: run
  `tools/people/make_morphs.py` three times (its first lines say how), then `tools/bake_looks.gd`, then `tools/bake_moves.gd`.
  Pictures: `tools/look_shot.gd`; in the game `--hero=look.json`. Test `test_making_a_hero`.
- Clothes and hair (25 Dec): skirts and cloaks are cloth (`core/cloth_sim.gd`, `core/cloth_under.gd` the body under it, `world/outfit.gd`,
  cut by `world/outfit_form.gd`), hair and soft bodies `world/sway.gd`. After a change to `outfit_form.gd` or a person's model:
  `tools/bake_moves.gd` (`-- 1/4` to `4/4` side by side). Tests `test_limbs_never_cut_through_clothes`, `test_hair_sways_and_bodies_are_soft`.
- Plots and paths (25 Dec): `core/plot_plan.gd`, baked by `tools/bake_plots.gd` (then `--import`, then `tools/bake_days.gd`); `world/crops.gd`.
- Insides (25 Dec): `core/home_plan.gd` (homes, `common_room` for inns), `world/homes.gd` (the door that opens, who is in), `world/inside.gd`,
  `world/furniture.gd`. Inn signs: `world/inn_sign.gd`, painted by `tools/signs/paint_signs.py`. The doors are baked with the days (`homes`). By eye: `tools/inside_shot.gd`. Tests `test_every_home_can_be_entered`.
- Weather (25 Dec): `core/weather.gd`, `world/sky_rig.gd`, `world/rain.gd`; `--weather=rain` holds one. Test `test_the_weather`.
- Flames: `world/fire.gd` with `shaders/flame.gdshader`. Sounds: `world/sounds.gd` with its own slider in the menu.
- Playing without hands (25 Dec): `world/play_through.gd` plays a list of steps with real key presses and takes pictures:
  `godot --fixed-fps 20 --path . -- --shot=out.png --play=steps.txt --lite`. It needs about 14 GB without a graphics card: run nothing beside it.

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
- Open: more townsfolk and things for them to do, a cloak.

## Stage 3 (fighting), done (PR 3)
- Rules, tested: `core/fighter.gd` (blows with wind-ups, glint on great blows, power attacks,
  timed blocks that stagger, guard breaks, rolls with safe frames, Breath, sneak attacks, blade
  arc), `core/fight_turns.gd` (at most two foes press at once; one wolf at a time) and
  `core/wolf_pack.gd` (crouch tell, spring, ring, fleeing, gait choice).
- Sword moves are posed by hand (`tools/people/fight_moves.py`): guard, quick blow, power blow,
  block, hit, dodge. Stagger and fall are CMU mocap (91_59, 90_16). The sword is made in code
  (`world/weapon_factory.gd`).
- Hero controls: left click (tap quick, hold power), right click block, Alt dodge, R draw/sheathe.
  Health and Breath bars (`world/fight_hud.gd`).
- Brigands: four by the Road between the start and Bree (`WorldLayout.brigand_camp()`). They
  notice you, draw, circle and take turns (`world/foe.gd`, `world/fight_director.gd`).
- Wolves: Marcus chose Grab3D's detailed CC0 wolf. `tools/creatures/make_wolf.py` fits a quadruped
  skeleton to it, turns its head to the front, and makes the moves in code (idle, walk, stalk,
  trot, gallop, crouch, lunge, hurt, fall). Fur shells on top. A pack of four dens west of the
  start (`WorldLayout.wolf_den()`), rings the hero and springs one at a time (`world/wolf.gd`).
  Rebuild: download https://grab3d.com/dl/wolf/wolf.glb to /tmp/wolfdl/ and run
  `blender -b --factory-startup --python tools/creatures/make_wolf.py -- assets/creatures/wolf.glb /tmp/wolfdl/wolf.glb`.
- Joints: every elbow, knee and wolf leg bends anatomically, guarded by a test (see DECISIONS).

## Stage 4 (bow, sneaking, first person, arts), done (PR 4)
- Sneaking: foes see you in a 120° cone (18 m, 8 m sneaking); wolves smell you (25 m, 11 m).
  The sneak eye above the bars opens as they notice you (`core/awareness.gd`, `world/sneak_eye.gd`).
- First person: the hero's arms rise with the view so you see them when you look down
  (`world/first_person_arms.gd`).
- Bow: B takes the bow out, hold left click to draw, release to loose, right click cancels.
  Arrows fly with gravity and drag and stick in the ground (`core/archery.gd`, `world/arrows.gd`).
  Holding a full draw too long costs Breath. 24 arrows.
- Arts on hotkeys 1-0, - and =, paid with Spirit, each with a cooldown (`core/arts.gd`):
  1 Song of Mending (heals over 4 s), 2 Kindling (a fire where you look, not in town; burns foes,
  scares wolves), 3 Cry against Beasts (wolves flee for 8 s), 4 Hush (foes notice you far more
  slowly for 15 s). Slots 5-12 are free for later arts. Hotkey bar and Spirit bar on the HUD.

## Stage 5 (E to use, talk, the HUD), on branch `stage-5-use-talk-hud`
- E uses what you look at, or someone right beside you; the prompt at the foot of the view says
  what ("E  Talk to Hal Appledore", "E  Pick up arrow"). Rules in `core/use_pick.gd`; things that
  can be used carry a `Usable` node (`world/usable.gd`).
- Talk page (`world/talk_page.gd`): parchment, the person's name, their words, your questions.
  Rules from spec section 6 in `core/talk.gd` (asked ones greyed and last, choices rule out
  alternatives, one goodbye). Time stops while talking. Number keys pick a line.
- The folk of Bree have names and three different talks (`core/talk_book.gd`), about the
  brigands on the Road and the wolves to the west. The story's own people come in stage 6.
- Arrows in the ground can be picked up again with E.
- HUD option B (`world/game_hud.gd`): carved compass band with the sun or moon, the date and
  season, sliding N/NE/E letters and markers (Bree, the West-gate, the wolves' den, the Chetwood;
  faint until found; foes near in red); "New place found" under it; Breath, Health and Spirit as
  carved bars (they fade away when full and calm); the twelve hotkey slots in a carved frame.
  Fonts are the player's own serif system fonts, so no font files are shipped.
- Bree's houses are set into the hillside: the floor is level with the ground at the front door
  (steps where needed), the back runs into the slope (`TownPlan.floor_height`, `door_steps`).
- Collisions: Bree's houses are solid, and so are tree trunks and rocks in the 3 x 3 cells around
  the hero (`world/solids.gd`, `Scatter.solid_radius`). Before this you could walk through them.

## After stage 5
- Brigands' own move: a front kick (posed by hand, `kick` clip) that a guard cannot stop. They
  use it on a hero who keeps the guard up; roll away from it (`Fighter.Blow.KICK`).

- Chapter 1 started (Marcus chose: the old game's Bree tales, reworked). Plan in the Claude Doc
  "Wayfarer: Arda, chapter 1 plan (Bree-land)". Quest engine in `core/quest_state.gd` (stages,
  endings, flags, bag, gold, echoes, triggers), talk graphs in `core/dialogue.gd` (talk rules
  kept for every conversation), data in `core/quest_book.gd`: Trouble on the Archet Road with
  Barliman, Wat and Ulbert, all six endings played by the tests.
- In the world (`world/story.gd`): Barliman at the Pony's door and Wat beside it (talk with E);
  Ulbert's band camps in a Chetwood clearing (`WorldLayout.brigand_camp()`, about 1 km east of
  Bree) with a fire, a lean-to and Wat's strongbox. They watch you and talk first (`Foe.parley`);
  they fight if you strike, choose to fight, or are seen taking the box. Spared or paid off,
  they leave. Journal on J. The quest you follow shows as a gold pin on the compass with its
  name, task and distance under it. Echoes show as a line on screen days later.
- Checked in game (20 Dec): Barliman's and Ulbert's talks, the camp, the quest line and pin.
  Every talk turns the speaker to you and frames them (`Usable.face_for_talk`). HUD lines wrap.
  Build: `WayfarerArda-chapter1-step1.zip`. The software renderer here takes ~15 s a frame in
  the Chetwood; that is this machine, not the game (tree collisions ruled out with `--nosolids`).
- Still to do in step 1: Barliman should look older and stouter (his hair shows brown).
- Story people are made by `make_townsfolk.py` too (STORY list, `assets/people/story.json`).
- The old game's text was read from its live site (the repo `vighardt/Wayfarer` is not reachable
  from here yet).

## Chapter 1, step 2 (branch `chapter1-step2-pony`)
- The Pony's common room (`core/inside_plan.gd`, `world/inside.gd`): E on the front door goes in,
  E on the inside door comes out. Hearth with fire, bar, tables, benches, barrels, lanterns.
- Inside: Barliman (grey hair now really grey: `PersonLook.greyed`), Wat, Nob, Strider.
- The Squint-eyed Man (`QuestBook` "squint_eyed"): Nob's tip; behind Ferny's house at night,
  sneaking, you overhear; tell Strider or Barliman, confront them, or keep quiet. Ferny stands in
  his doorway by day.
- Ponies off the Tether (`QuestBook` "ponies"): the notice by the Pony's door, Brannock at his
  stable, three clues (straw, latch, oats towards the South-gate), Ferny's friends with the bay
  and the grey at `WorldLayout.camp("pony_thieves")`, lead the ponies home (`world/pony.gd`).
- Shot args: `--inside`, `--place=pony_door|ferny_garden|stable|pony_camp`, `--squint=stage`,
  `--ponies=stage`, `--person=strider|nob|brannock|...`.

## Chapter 1, step 3 (branch `chapter1-step3-archet`)
- Archet and Staddle (`core/village_plan.gd`, built by `world/bree.gd`, on the compass).
- The Wolves at Archet (`QuestBook` "archet_wolves"): Nat Rushlight by the Pony's door; the farm
  at Archet's north edge with a well and a barn; two rushes of wolves from the north
  (`FightDirector.add_wave`), Nat shooting; three things to see; Nat's choice.
- Shot args: `--archet=stage`, `--place=farm`.

## Chapter 1, step 4 (branch `chapter1-step4-canon`)
- `core/canon_days.gd`: the hero comes on 25 September; the canon days follow.
- Strangers on the Road (`QuestBook` "strangers"): Barliman from the 28th, Harry at the
  West-gate, Strider, the watch at dusk (a black horse on the Road), Barliman's letter.
- The Night of the Raid (`QuestBook` "raid"): the ostler after the raid, Ferny's friends on the
  Chetwood road, the hobbits leaving with Strider and a thin pony.
- The four hobbits in the Pony from the 29th at dusk until the raid.
- Shot args: `--day=N` (272 = 29 September).
- Build size: people textures VRAM-compressed, rough maps 1024 px; step 4 zip is 410 MB.

## Overnight polish (branch `overnight-polish`)
- Ponies' front knees fold back, never bow forward; horse anatomy table in the joint test.
- Barliman older and stouter (extra MakeHuman targets for story people).
- Nat can be bitten and brought down (wounded, not killed) at the Archet farm (`core/prey.gd`,
  `FightDirector.allies`).
- Still open: Kár and companions (plan question), sitting, fire spreading in dry grass, finger bones.

## Hunting and the hearth (branch `hunting`)
- `core/quarry.gd` (rules), `world/beast.gd`, `world/herds.gd`; game is `FightDirector.game`.
- Fires offer "Cook at the fire" (`Fire.cook_at`); Q eats (`Herds.eat_best`); `Fighter.breath_regen`.
- `tools/hunt_check.gd` runs a deer and a boar with a live tree; `tools/creatures/make_beast.py`.
- Still to do: hares. The hero crouches over a beast while dressing it (`Beast.DRESS_TIME`). Hides sell to Tam the shepherd in the wilds.

## Chapter 2 (branch `chapter2-land`), started 20 Dec
- Plan: Claude Doc "Wayfarer: Arda, chapter 2 plan (the road east)". Marcus chose "Add the land east
  to Weathertop" (20 Dec).
- The land is a rectangle (`WorldLayout.MIN`, `EXTENT`, `rim_distance`), now 8 x 4 km (x from -2048
  to 6144). `HeightMap.RES_X/RES_Z` (4097 x 2049), `GroundMask.RES_X/RES_Z`, `Scatter.cell_count()`
  is a Vector2i. The baked height file is 33.6 MB.
- Step 1, the land east (done):
  - The Road runs on east past Weathertop's south side to the Last Bridge (5300, 182) and on to the
    rim. The Mitheithel winds north-south at x about 5300 in a broad valley (sides about 1 in 14) with
    a channel; the Road's grade test skips the bridge deck (`WorldLayout.on_bridge`).
  - Weathertop (3150, -170): a steep bare cone, 115 m over the land, a flat crown with a ring of
    broken stones; the dell under its north-west side. The Weather Hills run north from it.
  - The Midgewater (2150, -560): a marsh floor round one water sheet at `marsh_level()`, pools
    and tussocks. The Forsaken Inn (1000, 252): a roofless ruin by the Road.
  - East of the Chetwood the woods thin out; Weathertop has no trees, the hills only a few.
  - `world/east_land.gd` builds the water, the bridge (solid), the inn and the ring.
  - New compass markers: hill, ruin, marsh, bridge (and inn, camp, cave, which had no picture).
    `Places.KINDS` lists them all and a test checks the band draws each.
- Performance: only the coarsest terrain level is kept for the whole land; the two finer ones stream
  round the camera (`TerrainWorld.STREAMED`). Where a finer level is missing, the next built one
  shows from the camera out (`_cover`), so no holes. Memory in the screenshot tool: 6.9 GB peak vs
  6.5 GB on the 4 km land (software renderer), load 61 s vs 57 s.
- Fixed an old bug: visibility margins on terrain levels and tree levels gave each its own
  hysteresis, so a 256 m square of land (or trees) could be hidden at both levels at the hand-over
  distance. No margins now; a test checks every file in world/.
- Canon fix: the raid is in the small hours of 30 September (Tale of Years), not 1 October.
- Step 2 (20 Dec, after Marcus's notes):
  - The tale waits for the hero (`core/tale.gd`): beats START, STRANGERS, HOBBITS, RAID, LEFT. Days
    and nights pass, but the calendar is held short of the next beat's day; a beat begins only on
    the hero's doing (Barliman's worry taken up; the riders' quest done, then dusk; the hobbits or
    Strider met, then the small hours; coming by the Pony the morning after). `state.time` counts
    lived days (echoes, herds); `SkyClock.day_cap` holds the date. `--tale=n` for screenshots.
    A test checks no quest or line hangs on a date ("before"/"after").
  - A medieval Road: `WorldLayout.road_path()` is a winding line (Catmull-Rom through ROAD, then
    swings up to 20 m) found through a 64 m grid; Bree's streets keep their line. Width and wear
    change along it (`road_half_width`, `road_wear`); the mask's A channel says where across the Road
    a point is, so the shader draws cart ruts and a grass strip down the middle on quiet stretches.
    The Road follows the swells of the land. The bake now takes about 5 minutes.
  - The land after the books: Barrow-downs (bare downs with barrows) south-west, South Downs
    south-east, rising heath north, the Trollshaws' wooded hills past the Last Bridge (the Road
    threads a valley), Combe in a deep valley east of Bree-hill, the Greenway crossing just west of
    the West-gate. The rim mountains are gone: `world/horizon.gd` carries the land 5 km past the
    edges (baked `horizon.f32`, far trees as cheap crowns in `horizon_trees.f32`) and unseen walls
    stand 30 m inside the edge.
- The Grey Rider and Spies on the Road (branch `chapter2-grey-rider`):
  - Two new tale beats (`core/tale.gd`): GREY_RIDER (30 September) begins when the hero is near the
    Pony at night after the hobbits have left; EAST (1 October) begins the next morning once the
    hero has talked with the grey rider (flag `met_gandalf`).
  - Gandalf sits by the Pony's fire as "the grey rider" (`gandalf` in `core/inside_plan.gd`). He asks
    after the hobbits; the hero tells all, holds back, or never finds him (quest `grey_rider`).
    He is built like the others, with a beard that follows the jaw, a moustache and a tall hat
    (`make_person.py`: "a beard and a tall hat").
  - Spies on the Road (quest `spies`, `core/spy_watch.gd`, `world/spy.gd`): Ferny's squint-eyed
    lodger walks from the South-gate to the Forsaken Inn, looking back now and then. Seen on the
    Road, he runs; unseen, he writes at the ruin's hearth; the hero can take his letter (signed F.,
    naming Underhill), let him flee, or read the sign he leaves on the hearth.
  - `--tale=n` now also turns the calendar to that beat's day (pictures only).
- More detailed people, pass 1: faces and skin (branch `people-detail`, Marcus asked 20 Dec):
  - Every body is subdivided once (about 63k triangles; Godot's own LODs lighten it at distance).
  - `tools/people/skin_detail.py` bakes, for each person on their own body: a normal map with the
    lines of age where faces fold (forehead, frown, crow's feet, under the eyes, nose to mouth,
    mouth corners, neck; depth by age), a roughness map (oily forehead and nose, wet lips), and life
    in the colour (flushed cheeks, nose and ears, shadow under the eyes, mottling, age spots).
  - Pores and the fine net of skin furrows: a seamless tile (`assets/people/skin_pores_nor.png`,
    `tools/people/make_pores.py`) laid over the skin as a detail normal through a second UV set.
  - High-poly eyes with a clear cornea and a wet clear-coat highlight.
  - Skin maps are imported at 1024 (roughness 512; only the hero's normal map at 2048), so the
    build fits the shared folder's 500 MB per file. The zip must be made with `zip -9` now (510 MB);
    passes 2 and 3 need room found (e.g. smaller crowd textures) before they add more.
  - Passes 2 (layered clothes and gear) and 3 (strand hair and beards) follow (Marcus chose all three).
- More detailed people, passes 2 and 3 (branch `people-gear-hair-marsh`, Marcus: "go ahead with
  the next two phases and the next step together"):
  - Room first: cloth, hair, eye and teeth pictures are shared by everyone. Garments carry only a
    material name (`<part>~<fabric>`); `world/person_look.gd` lays the CC0 fabric textures from
    `assets/textures/` and the shared MakeHuman pictures from `assets/people/shared/` on in Godot.
    Over 500 per-person textures went; only each person's own skin maps stay.
  - Layered clothes: shirt collar and cuffs under the tunic, trim on the skirt's hem, aprons,
    folds in the cloth (elbows, waist, knees, boot tops, skirt), belt buckle in metal, pouch, knife.
  - Cloaks lofted from each body (knee or ankle length, hood down or up), weighted to the body
    and swinging on six spring chains; they hang on the legs' colliders. Who wears what is in
    `make_townsfolk.py` (`dress`): Strider's long hooded cloak, Gandalf's grey ankle cloak,
    the hobbits' travelling cloaks, the hero's wool cloak with the hood down.
  - Strand hair: hundreds of thin hair cards grown over each hairstyle and beard, with a strand
    picture made by `tools/people/make_strands.py`, drawn with alpha to coverage.
  - Tests: each person has collar, cuffs, buckle and hair cards; a cloak in the spec means a Cloak
    mesh and its spring chains; every picture is found; people textures are skin only.
- The Midgewater (chapter 2, 2 October), same branch:
  - `core/marsh.gd` (rules) and `world/midgewater.gd`: reed beds over the wet ground, an old plank
    way winding through the marsh between pools, Cobb Fenn's hut on stilts at the south-west edge,
    three lamp posts beside the planks, and midges round the hero in the marsh.
  - Off the planks the mud slows you (down to 0.6); the midges slow your breath (0.55) unless a lit
    lamp's smoke or a fire keeps them off.
  - Quest "Lamps in the Midgewater": Cobb Fenn (not in the books, an old fowler) gives tallow with
    bog myrtle; light his three lamps and he tells you of the Ranger and four little folk going
    east two days ahead. Or leave them dark. Both endings have echoes.
  - The tale: coming into the marsh after the grey rider's morning is the 2nd of October.
  - Tests: `test_the_midgewater`. `ONLY=test_name` runs one test.
- Lights on Weathertop (chapter 2, 3 and 4 October), branch `weathertop-lights`:
  - `core/weathertop.gd` (rules) and `world/weathertop_lights.gd`. After the Midgewater, the first
    night with the hill in view (600 to 2300 m off, from the west) is the 3rd: white flashes burst
    over the crown, in runs with dark between. They are never seen from close by: the hero takes no
    part in that fight.
  - The next morning is the 4th. Quest "Lights on Weathertop": climb to the crown, then find
    scorched stones, the flat stone with a mark and three strokes scratched on it (left where it
    lies, for those it is meant for), and many heavy boot-prints in the dell. Echo after two days.
  - `--flash` holds the flashes bright for pictures. Tests: `test_lights_on_weathertop`.
- People who look different (Marcus, 20 Dec: "each person should look completely different";
  canon people as the books describe them), branch `people-variety`:
  - Faces: `make_townsfolk.py` draws each person on 58 MakeHuman face axes (head shape, brow,
    eyes, nose, mouth, jaw, cheeks, ears, neck) plus a few body ones; its own random numbers each.
  - Hair in 16 colours, longer or shorter locks; Men with beards, short beards, moustaches,
    stubble or clean chins; baldness ("crown", "receding"); complexions (fair, pale, ruddy,
    weathered, tanned, olive, sallow, swarthy, freckled) laid into the skin by `skin_detail.py`,
    with stubble shading on the jaw.
  - No two people share more than four of hair style, hair colour, facial hair, complexion,
    eyes and baldness (`make_distinct`); tests `test_everyone_looks_different`.
  - Drawn in toward the middle since 23 Dec (`NEAR`, `NEAR_WOMEN`, `NEAR_FAIR`): sixty wide draws at
    once made caricatures. Bodies and necks keep the full draw (they set the skeleton). Test
    `test_faces_are_believable`. `skin_detail.py` bakes shadow into hollows, lines, lips and lid rims;
    the whites of the eyes are dimmed in `person_look.gd`. Thin locks run past the hair's front edge
    (`hair_cards(..., brow=True)`), so no hair ends in one clean cut over the brow.
  - After changing only faces, hair or clothes: build with `"animations": false`, then
    `tools/people/graft_moves.py old.glb new.glb` (turns the neck's moves to the new head; checked
    against a full build, worst difference 0.02 degrees).
  - Canon looks (`LOOKS`): Barliman short, fat, bald and red-faced; Strider tall, lean, pale and
    stern, shaggy dark hair flecked with grey, grey eyes; Gandalf old with a long white beard,
    bushy brows and a long nose; Frodo fairer, taller than Sam, cleft chin; Sam stout and brown;
    Pippin slight and young; Bill Ferny swarthy and sneering; the southerner squint-eyed and
    sallow; hobbits' ears a little pointed and no beards; Bob the ostler is a hobbit, as in the
    books. Test `test_canon_people_look_as_described`.
- Crouching (Marcus: the first-person view did not come down): standing still while crouched
  played the sneak clip at rate 0, which also froze the blend, so the body stayed upright. Now a
  posed low crouch ("sneak_still", `fight_moves.py`), no clip ever plays at rate 0, and
  `test_crouching_lowers_the_eyes` checks the eyes come down on the real hero model.
- The dell under Weathertop (6 and 7 October): `core/weathertop.gd`, `world/weathertop_night.gd`.
  At dusk on the 6th, near the hill, a fire in the dell (the Ranger and the four hobbits). In full
  dark five black shapes (a hooded "wraith" model, no face) climb the slopes to the dell's lip,
  stand, go in; fire and a cry; they flee. Near the dell a dread slows the hero to a crawl: the
  hero never joins that fight. On the 7th the camp is empty: thrown brands, prints going east (a
  laden pony), withered grass where the shapes stood. Quest "The Dell under Weathertop", endings
  "watched" and "dread". Test `test_the_dell_under_weathertop`.
- The Last Bridge (8 to 11 October): `core/last_bridge.gd`, `world/last_bridge_riders.gd`. Once the
  empty camp is read, coming within sight of the bridge (1.1 km, from the west): three black riders
  on black horses hold it, facing west; a dread keeps the hero back. After a night in sight of them,
  the next day while the hero watches: a rider of the Elves (Glorfindel, unnamed in the game: tall,
  golden-haired, in white, on a white horse, a soft light about him) comes down the Road from the
  east; the riders fly west along the Road and off it into the wild; he halts on the bridge, lays a
  pale green stone, and rides after them westward (as he tells it in the books). The hero may look
  at the stone and leaves it (it is the Ranger's token). Quest "The Last Bridge", ending "token".
  Riders sit their horses with a hand-posed "ride" clip. Test `test_the_last_bridge`.
  Pictures: `--tale=12` (held) or `--tale=13 --white=20` (the white rider, 20 s on).
- The land runs on east to x = 8192 (EXTENT 10240 x 4096): the Road winds on through the
  Trollshaws' steep, rounded, wooded hills (`TerrainHeight._troll_hills`), then the land falls
  toward the Loudwater and rises into the first foothills.
- 13 October (`core/stone_trolls.gd`, `world/trollshaws.gd`): after the stone is laid and a night
  has passed, in sight of the bridge by day: the Ranger leads the pony with Frodo riding it, Sam,
  Merry and Pippin walking, down the Road from the west; on the bridge he stoops and takes up the
  stone; past the bridge they turn north off the Road into the hills. Come within 30 m and the
  Ranger looks hard at you and they go on quicker; no talk. Picture flag `--party=seconds`.
- The three trolls: a clearing up in the hills (`WorldLayout.TROLL_CLEARING`), three trolls of
  stone (the "troll" person, 2.4 times size, posed and frozen, all one rock material), one
  stooping and two standing, an old bird's nest behind one's ear; after the party has gone by, the
  ashes of their small fire. Quest "The Three Trolls" (watch, trail, clearing; ending "stone").
  Test `test_the_stone_trolls`.
- The Loudwater (Bruinen): `WorldLayout.loudwater_x`, from the north-east to the south-west, deep
  with a stony bed; the Road wades it at the Ford (`WorldLayout.ford()`, about 0.6 m deep), the
  banks coming down gently either side. No grass or trees in it.
- 20 October, the flight to the Ford (`core/ford.gd`, `world/ford_flight.gd`, `shaders/flood.gdshader`):
  once the trolls are found, near the Ford (700 m, west side) in the afternoon. The white horse with
  Frodo alone on it races down the Road, crosses and stands on the far bank; nine black riders
  halt at the water, then ride in; a white-crested flood comes down from upstream and sweeps them
  away, while the Elf, the Ranger and three hobbits stand with fire on the west bank. A dread near
  the riders. Quest "The Ford of Bruinen", ending "flood". Pictures: `--tale=15 --ford=59`.
  Horses with riders are shared code now (`world/mounts.gd`). Test `test_the_ford_of_bruinen`.
- Rivendell (`world/rivendell.gd`, `WorldLayout.RIVENDELL_*`, `rivendell_gorge`): the Loudwater
  runs north into a deep wooded gorge under high moors. The house of Elrond stands on a shelf
  above the east bank: a long hall with a pillared porch and gallery, two wings, a tower,
  terraces, lamps, a narrow stone bridge without a rail and three waterfalls. Windows glow at
  night. Three Elves of the house (`elf_1` to `elf_3`); one welcomes the hero after the Ford.
  Quest "Rivendell", ending "guest". Test `test_rivendell`. Pictures: `--tale=15` near (8000,-560).
- The days before the Council (`core/council.gd`, `world/council_days.gd`): after a night in
  the valley as a guest, 24 October: the little one has woken; the hobbits, Bilbo and the wizard
  and the Ranger are on the terrace by day, and Bilbo can be talked to (quest "Many Meetings").
  A feast that night. 25 October: the Council sits on the porch all morning (Elrond, Gandalf,
  Glorfindel, Legolas, Gimli, Gloin, Boromir, Strider, Bilbo, Frodo); the Elf of the house keeps
  the steps and the hero is put back to the gardens. At noon it breaks up (quest "The Council",
  ending "over"). New people: bilbo, elrond, boromir, gloin, gimli, legolas.
  Test `test_the_council_of_elrond`. Pictures: `--tale=16` (terrace), `--tale=17 --hour=10`.
- The winter and the Company (`core/company.gd`, `world/company_sets_out.gd`): after the
  Council the Elf of the house offers the hero the winter's rest; choosing it lets the two months
  pass. 25 December (beat COMPANY): word goes round that a company sets out at dusk. At 15:15 the
  nine and the pony come down from the porch, cross the narrow bridge and go away south down the
  valley's west side (quest "The Winter in Rivendell", ending "gone"). The hero only watches.
  Test `test_the_company_sets_out`. Pictures: `--tale=18 --company=75`.
- Builds are now two zips (exe, and the game data) because one zip passed the 500 MB limit.
- The Shire and the west, part 1: the land (Marcus chose the Shire, at the east's scale, 21 Dec).
  The land is 4 km wider to the west (x from -6144). `WorldLayout`: the Brandywine (`brandywine_x`,
  46 m wide, level 9) and the Brandywine Bridge on the Road (`world/stone_bridge.gd`, shared with
  the Last Bridge); Buckland on the east bank behind the High Hay (`high_hay_x`, a tall hedge with
  unseen walls and one gate at z 640); the Old Forest (dense) between the Hay and the Barrow-downs,
  which moved to (-640, 1320) between the Forest and Bree; the Water (`THE_WATER`, its level from
  `TerrainHeight.water_level`, never rising) past Hobbiton and through Bywater's pool to the
  Brandywine; the Hill at Hobbiton; the White Downs by Michel Delving; the wooded Green Hill
  Country. The Shire's land is gentler (`WorldLayout.shire`). The Road runs on west past
  Frogmorton, Bywater and Waymeet to Michel Delving. Places added to the compass. Test
  `test_the_shire_and_the_west`; rule test `test_the_road_is_never_indexed_by_number`.
  `road_along()` now measures the Road as drawn. The bake takes about 18 minutes.
- The Shire, part 2: villages and hobbits (`core/shire_plan.gd`, `world/shire.gd`). Hobbit-holes
  (turfed banks, round painted doors and windows lit at night, chimney pots): Bag End near the top
  of the Hill with Bagshot Row below, the Party Tree in its field, Hobbiton's mill on the Water;
  Bywater with the Green Dragon by the pool; Frogmorton with the Floating Log on the Road; Michel
  Delving's holes and the Town Hole under the White Downs; Brandy Hall (three doors, two rows of
  windows) in Buck Hill with Bucklebury round it, and the Bucklebury Ferry (E at either stage).
  Thatched cottages from `ShirePlan.cottages`, built by `world/bree.gd`. Six Shire hobbits
  (`assets/people/shirefolk.json`, made at the end of make_townsfolk.py), placed by
  `ShirePlan.folk_plan` and run by the same `Townsfolk` crowd code; three Shire talks in
  `TalkBook.SHIRE_TALKS`. Heights are now stored zstd-compressed and quantized to 1/256 m.
  Holes are dug into the land (`TerrainHeight._dug`: a level yard, the bank behind under a turfed
  hood; shape from `ShirePlan.hole_shape`). Also Stock, Bamfurlong with Farmer Maggot (story person,
  talk "maggot"), Crickhollow, Tuckborough and the Great Smials. Shire cottages are lower than
  Men's, with golden thatch. Tests `test_the_shire_villages`, `test_the_shire_hobbits`; rule tests
  `test_every_script_loads` and every test being in the run list.
- The Shire in January 3019 (beat RUFFIANS, `world/shire_tale.gd`, places in `ShirePlan`): after
  the Company has gone, Rangers bring word (quest "Word from the West"); crossing the Brandywine
  by day turns the calendar to 24 January 3019. Quest "The Gatherers": the landlord of the Green
  Dragon, his sister's stores carried to his cellar, Bill Ferny and the squint-eyed southerner at
  her door at dusk, and word carried to a young Took at the Great Smials. The Men keep their hold
  (the four hobbits end it in November). The calendar now counts on past 31 December
  (`Places.in_year`). Test `test_the_gatherers`. Picture flags: `--tale=19 --quest=gatherers:dusk`.
- The Thain's Bounds (beat BOUNDS, 2 February 3019, `world/shire_tale.gd`, places in `ShirePlan`):
  after the gatherers, the young Took asks the hero to stand a night's watch at the bounds-stone,
  where the lane from Bywater meets the foot of the Green Hill Country (a low hedge with a gap,
  `ShirePlan.bounds_stone`). Coming there at dusk turns the calendar to 2 February; after a while in
  the dark four of the Chief's Men walk up the lane with a lantern (`Foe.goal`), halt short of the
  stone and their leader hails the hedge (talk "bounds_leader"). Bluff them (an arrow at his feet)
  and they go: ending "turned"; or fight, the Took shooting from the hedge (`world/ally_archer.gd`,
  shared with Nat at Archet), and once half are down the rest run (`FightDirector.rout`,
  `Foe.fleeing`): ending "held". Tookland holds, as in the books. Striking one while they talk
  starts the fight. The lane and hedge are kept clear of trees (`ShirePlan.on_bounds_lane`).
  Test `test_the_thains_bounds`. Picture flags: `--tale=20 --quest=thain_bounds:men`.
- The Lockholes (beat LOCKHOLES, 17 February 3019): after the bounds, the landlord of the Green
  Dragon gives the hero a basket for Will Whitfoot, the Mayor, shut in the Lockholes (the last hole
  east in Michel Delving's row, `ShirePlan.lockholes`, an iron grating over its door, a lantern on a
  post). Coming within 80 m turns the calendar. A guard (`lock_guard`) sits by it: by night he dozes
  (`Foe.dozing`: a sneaking hero is noticed far more slowly), by day he watches. Pass the basket
  through the grating unseen ("sneaked"), pay him 5 ("bribed"), or fight him ("fought"); the Mayor
  never comes out (talk "mayor"). Test `test_the_lockholes`. Picture: `--tale=21 --quest=lockholes:door`.
- The Chief's gate on the Brandywine Bridge (after the Lockholes; `ShirePlan.bridge_gate`, built
  in `world/shire_tale.gd`): a spiked bar across the Road at the bridge's Shire end (solid while
  shut), a hut, two keepers (`gate_men`) who hail a hero coming up to the bar. Pay 2 ("paid") or
  fight: one down and the other runs ("forced"); the bar swings up. Test `test_the_bridge_gate`.
  Picture flag `--quest=lockholes:done:sneaked` completes a quest for pictures.
- Word to Buckland (beat MARISH, early March 3019): after the Lockholes the young Took gives the
  hero the Thain's letter for the Master of Buckland, to go by Farmer Maggot (`ShirePlan.maggot_spot`).
  Coming within 120 m of Bamfurlong turns the calendar; two of the Chief's Men sit by a fire on the
  lane from Stock (`ShirePlan.watchers_camp`), dozing at night. Reach Maggot unseen ("unseen"), be
  seen and tell them a tale of mushrooms ("seen"), or fight (one down, the other runs: "fought").
  Test `test_word_to_buckland`.
- Hobbit-hole windows have glazing bars and a warmer, lower glow at night (they read as lamps before).
- Buckland's Answer: after Word to Buckland, Maggot has the Master of Buckland's reply; carried to
  the young Took it ends the errand (10 pennies from the Thain). Checked in `test_word_to_buckland`.
- Dozing guards (Lockholes, Maggot's lane) sit hunched in the low crouch until roused (`Foe.dozing`).
- Solved 23 Dec: the soft white blobs that sometimes hung in pictures (first seen 21 Dec) were single
  broken pixels spread by the glow. At a grass blade's edge the interpolated height can fall just
  below 0, and `pow()` of that is NaN. Whatever goes into `pow()` in a shader is now held at 0 or
  above; test `test_shaders_never_flash_white`.
- Chimney smoke takes the light (`Bree.add_smoke`, per-vertex shading): grey by day, dark at night.
- Pictures on this machine: `VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a godot --path . -- --shot=...`;
  Godot 4.7 and its export templates have to be downloaded into a fresh container
  (github.com/godotengine/godot/releases/download/4.7-stable/). Run one picture at a time (memory).
- The seasons (`core/season.gd`, `world/season_rig.gd`): broad leaves turn in October and fall
  in November, bare until April; the grass goes to straw in winter; the Shire's garden flowers
  bloom April to October. Test `test_the_seasons_turn`.
- The journey west can pass as a rest: once word has come, the Elf of the house offers it; the hero
  wakes on the Road just east of the Brandywine Bridge, four weeks on (`ShirePlan.journey_end`,
  `WorldLayout.road_at`). Walking it is still possible.
- Hobbit-hole fronts (`ShirePlan.hole_layout`): the great warrens (Great Smials, Brandy Hall, the
  Town Hole) have tall stone fronts with round doors spread over them and windows spaced evenly
  between, mirrored about the middle; small holes have round windows in the face beside the door.
  Chimney pots smoke (`Bree.add_smoke`, shared with Bree). Test `test_hole_windows_sit_in_their_faces`.
- Out by day, home by night (`TownsfolkPlan.with_hours`): every townsperson in Bree and the Shire
  has their own hours (out from 6 to 8.30, home from 18.30 to 21); one in five who stand about stays
  out until 23.30. They go in or come out only when the hero is 30 m off. Test
  `test_folk_go_home_at_night`.
- The Fallen Door-stone (`core/fallen_barrow.gd`, `world/fallen_barrow_door.gd`, `InsidePlan.barrow`):
  the nearest barrow to the Road, at the north end of the downs, has a stone doorway with its door-stone
  fallen in the grass and a standing stone on its crown. By day you can go in (a passage of great
  stones, a chamber, a bier with gold at its foot); by night you won't. Take the gold or leave it
  (quest "The Fallen Door-stone", started by Nob's tale or by walking in). Insides now have a
  "barrow" style. Test `test_the_fallen_door_stone`; pictures `--inside=barrow`.
- Seed for the Sowing (Tale.SOWING, 20 March 3019): after Buckland's answer the Green Dragon's
  landlord asks the hero to get Bywater's seed corn out of the Men's shed by the pool
  (`ShirePlan.seed_shed`, `world/shire_tale.gd` `_build_shed`/`_sowing`). One guard, asleep on his
  bucket by night; lift the bar unseen, pay him 5 to look at the pool, or fight. Test
  `test_seed_for_the_sowing` (incl. the shed's place rules).
- Pony.setup works before the pony is in the scene tree (the engine error on every test run is gone).
- The Bonfire Glade (`core/old_forest.gd`, `world/bonfire_glade.gd`): a short way into the Old Forest
  from the gate in the High Hay, an old path leads to a wide clearing where the Bucklanders once burned
  the trees; old burnt ground, charred logs and black stumps. No tree grows in it or on the path
  (`Scatter.is_kept_clear`); on the compass. Every barrow on the downs now has a standing stone on
  its crown (`FallenBarrow.crown_stones`). Test `test_the_bonfire_glade`.
- The Shirriffs and the Rules (Tale.RULES, 6 April 3019): after the seed corn, coming into Frogmorton
  by day, three Shirriffs in feathered caps (`Person.give_cap`) stop the hero on the Road west of the
  Floating Log; talk them round, pay 3, or walk past. A notice board of the Rules by the inn's door
  ("Read"). Places `ShirePlan.shirriff_post/shirriff_spots/rules_board`; test
  `test_the_shirriffs_and_the_rules`.
- Better buildings (21 Dec 2026, Marcus: check the game through, better graphics for buildings). One
  builder makes every house in Bree, Archet, Staddle, Combe and the Shire (`world/bree.gd`), so all
  got: thick roof slabs with a ridge (rolled on thatch, tiles on slate) and barge-boards on slate;
  framed windows with glazing bars, dressed-stone sills and lintels, shutters on some; doors in a
  frame under a lintel with a step, painted one of five colours (`Bree.PAINTS`); chimney caps and
  pots; dark oak timber framing on the plastered houses (warm lime, not white); corner stones;
  inn signs on chains; thatch that never shines; about a third of windows dark at night. The Great
  Smials' front has a plinth, cornice, end pilasters and stone rings round its windows; the
  Forsaken Inn's walls are broken in steps, with fallen stones about.
- Found and fixed on the check: Archet and Combe were built hobbit-low (`TownPlan.hobbit_built`:
  only the Shire, Buckland and Staddle are; test `test_houses_are_built_for_their_folk`); an engine
  error from committing empty house surfaces; cart ruts on the Road shone white at a low sun.
- Picture tour: `godot --resolution 1280x720 --path . -- --shot=/tmp/t.png --tour=views.txt --lite
  --zoom=0 --wait=3 --tour_wait=8`, one line per view "name x,z look_x,look_z height hour"; about
  1 to 2 minutes a view here with --lite (full quality is ten times slower).
- Rivendell (round 2): tall arched windows with pale stone surrounds and sills, a plinth, string
  courses and corner pilasters on the hall, wings and tower, bases and capitals on the porch's
  columns. The Pony's hanging lamps have lantern frames. Checked: Bag End up close, the Pony's
  common room, Rivendell by day and dusk.
- Still open: the soft white blob, seen again once at Bag End and once at dusk in Bree.
- Round 3 of the check (Marcus: "go ahead with both"): Archet, Staddle, Combe, Michel Delving,
  Weathertop fine. Fixed: old thatch on Men's houses read blue-grey (now weathered brown);
  Hobbiton's mill wheel was a flat disc on the grass, facing the wrong way (now rims, spokes and
  sixteen paddles, its axle out of the wall, standing in the stream and turning with the current);
  both stone bridges had arches half buried in the banks and read as flat walls (`StoneBridge` now
  sets its arches over the water only, an odd number of 8-12 m, with solid approach walls over the
  land, cutwaters on the piers, arch rings of dressed stone, a string course and parapet copings).
- The old mill's stone (Tale.MILL, 24 April 3019): after the Rules, the Green Dragon's landlord
  asks for the old mill's date-stone (his grandfather's name is on it) before the Chief's new mill
  buries it. At Hobbiton by day: stone footings, a timber frame twice the old mill's height,
  scaffold, a timber stack and a rubble heap beside the old mill (`ShirePlan.mill_site`,
  `mill_rubble`, `ted_spot`). Ted Sandyman (new person `ted`) lets it go when he reads his own
  grandfather's name on it, or sells it for 2; by night the site is empty and it can be taken.
  No fight. Test `test_the_old_mills_stone`.
- Bagshot Row (Tale.ROW, 20 June 3019; Marcus asked to continue, the card's recommended option):
  after the mill's stone the landlord asks the hero to see to old Gamgee at Number Three, Bagshot
  Row; the Men mean to dig the bank away and every hole must be empty by Midsummer. Stakes with
  rags along the Row, a handcart, the Men's foreman (a foe who parleys), old Gamgee (new person
  `gaffer`) on his step with his chair, tools and seed potatoes. Carry the three down the lane and
  he goes ("moved"); pay the foreman 5 to leave him till the autumn ("bought"); or fight the
  foreman ("fought", he goes anyway, head up). Places `ShirePlan.bagshot_row/gaffer_hole/
  gaffer_spot/gaffer_things/row_foreman_spot/row_stakes`; test `test_bagshot_row`.
- The wilds less empty (21 Dec 2026, Marcus: "add more ruins, shacks, etc. around the wilds"):
  `core/wild_places.gd` (rules, no nodes) and `world/wilds.gd` (builder). Seven named places, found
  and put on the compass: two ruined watch-towers (the Weather Hills' north ridge, the Lone-lands),
  a ruined keep in the Trollshaws, two fallen steadings (the Lone-lands, between Bree and the
  Brandywine), the woodcutter's hut at the Chetwood's edge and the shepherd's hut and sheepfold on
  the South Downs' edge (both with smoke). About 220 lesser sites by a rule (one try per 256 m
  cell): cairns, broken field walls, roofless huts, hunters' lean-tos, and milestones along the
  Road from Bree to the Last Bridge. Every site keeps clear of the Road, rivers, towns, villages,
  marsh, the Old Forest and Barrow-downs, the story's places and each other (`WildPlaces.is_wild`);
  trees keep off them (`Scatter.is_kept_clear`); too-steep lesser sites are left out. Ruins can be
  searched once for a few old coins ("Search"). Each site is one merged mesh per material. Test
  `test_the_wilds_have_places`.
- Fixes carry through (Marcus: "make sure that fixes like this carry through the game"):
  every mesh built with a SurfaceTool in world/ is finished by `MeshKit.finish` (normals where
  none were set, UVs projected where none were set, tangents always), so normal-mapped stone,
  wood and earth never draw as stripes again (the wilds' stone looked like planks); 20 places in
  13 files. Thatch is made in one place, `Roofing.thatch` (warm, never shining, both faces), for
  the houses, the marsh hut, story props and the wilds. Rule tests: `test_built_meshes_are_finished`.
- The folk of the wilds: Hob Thistlewood the woodcutter at his hut (a haunch of venison for five
  pennies, quest "The Woodcutter's Supper", and talk of the old towers and coin under their
  stones) and Tam the shepherd at his fold (buys deer hides for 3 and boar hides for 4, as often
  as you bring them). Out by day, indoors by night (`WildPlaces.FOLK`). Test
  `test_the_folk_of_the_wilds`.
- Travellers on the East Road (`core/road_folk.gd`, `world/road_travellers.gd`): after every
  140 seconds of walking the Road between the Brandywine Bridge and the Last Bridge (not in Bree),
  a party comes along it towards the hero from out of sight, 190 m off, walks by and is gone past
  240 m: two dwarves of the Blue Mountains going west (news of orcs in the mountains), a peddler
  (cold roast venison for 3 pennies) and a Ranger (a word of advice), in turn. They stop while the
  hero stands close or talks to them. The woodcutter's and shepherd's huts have small windows,
  lit at night. Test `test_travellers_on_the_road`.
- The old bridge (`WildPlaces.IN_WATER`): the broken piers of an older bridge in the Hoarwell,
  about 400 m south of the Last Bridge, out of its sight. The west abutment stands with wing walls
  and half an arch, one pier stands to the old deck, one is broken off over the water, one is a heap
  in the stream, and the east abutment has fallen low. Found and put on the compass; searchable for
  a few coins. It is the one wild site let into the water (the test checks it stands in the river).
- The Gatherers' Share (Tale.HARVEST, 24 August 3019): after Bagshot Row the Green Dragon's
  landlord sends the hero up to Farmer Cotton's, the Bywater house farthest from the inn (new person
  `cotton`). Stooks in the field, the Gatherer (a foe who parleys) with his cart and tally-stick in
  the lane, three sacks of barley by the door not yet counted. Carry the three round to the old
  root-cellar ("hidden"), pay the Gatherer 5 to count short ("bribed", he goes), or fight him
  ("fought"). Places `ShirePlan.cotton_farm/cotton_spot/harvest_sacks/gatherer_spot/harvest_stooks`;
  test `test_cotton_harvest`. New rule check: every beat has a name and a day.
- Bows for Bywater (Tale.ARMS, 12 October 3019): after the harvest the landlord, looking round
  his empty taproom first, says Bywater will want more than pitchforks; the young Took at the Great
  Smials gives a bundle of twelve old hunting bows ("not yet, but soon") for Farmer Cotton's
  root-cellar. From the beat a Man (foe who parleys) searches the top lane by day (8 to 19): come
  back after dark ("unseen"), pay him 5 ("bribed", he goes), or fight ("fought"). Test
  `test_bows_for_bywater`. This sets up Bywater rising when the four hobbits come home.
- The Shire rises (Tale.HOMECOMING, 1 November, and Tale.BYWATER, 3 November 3019): once the bows
  are hidden, coming to Farmer Cotton's in the late afternoon, the four ride home into Bywater and
  the horn is blown. Merry (in mail, a little taller), Pippin (black and silver), Sam and Frodo
  (no sword) are at Cotton's from then on (new people `merry_home`, `pippin_home`, `sam_home`,
  `frodo_home`). Merry asks the hero to hold the Road west of Bywater while the hobbits take the
  Men in the lane (the Scouring belongs to the hobbits). Standing on the Road there by day brings
  the battle's morning: the four brigands come along the Road from Waymeet at the hero; when all
  are down or fled, a shout and a horn from the lanes, and Merry comes out to say it is won
  (outcome "held"). Places `ShirePlan.homecoming_spots/waymeet_hold/waymeet_men_from`; test
  `test_the_shire_rises`.
- The battle's lane: on the battle's morning two farm carts lie across the lane up into Bywater
  and six hobbits with the Tooks' bows stand either side (`ShirePlan.battle_lane/battle_carts/
  battle_archers`), built out of sight, gone once it is over. A rise in the field hides them from
  the Road itself.
- Number Three (Tale.NEW_ROW, 6 April 3020): after the battle Sam asks the hero to help his old dad
  home; the winter passes, and coming to Bagshot Row by day in spring the Row is dug out fresh (the
  stakes are gone). Old Gamgee waits at Number Three in his best waistcoat; his chair, tools and
  seed potatoes are by the cottage down the lane (`ShirePlan.gaffer_cottage/new_row_things`), to
  be carried back up (outcome "home"). Test `test_number_three`.
- Hedges along both sides of the lane from the Road up into Bywater (`ShirePlan.lane_hedges`).
- Sam's Saplings (after Number Three): from the homecoming, stumps of felled trees stand along the
  Bywater lane outside the hedges (`ShirePlan.lane_stumps`). Sam, with his barrow and his little
  box, asks the hero to plant five young trees by them ("Plant a young tree by the stump"); he
  comes after with a pinch of grey dust at each root (outcome "planted"). Test `test_sams_saplings`.
- Hedges are never bare: every leaf-card hedge uses `TreeFactory.hedge_material` (rule test).
- Crickhollow as the book has it: wide and low, a turf roof, round windows and a big round green
  door (`Shire._build_crickhollow`, `ShirePlan.CRICKHOLLOW_SIZE`); no longer a thatched cottage.
- Staddle has hobbit-holes: four holes in the slope above its cottages (`ShirePlan.STADDLE_HOLES`),
  dug into the land like the Shire's (`ShirePlan.dug_land`), checked by the same hole rules.
- Bree has hobbit-holes too: five up the hill above the houses, inside the dike, looking west
  (`ShirePlan.BREE_HOLES`); houses keep clear of their banks.
- The Party Tree is cut down by the Chief's Men from the summer Bagshot Row is emptied (Tale.ROW):
  the stump and the lopped trunk lie in the field when the hobbits come home; from spring 3020
  (Tale.NEW_ROW) it is cleared and a young silver-stemmed mallorn grows in its place, ringed with
  stones (`ShireTale._build_party_field`, `ShirePlan.party_tree_standing`).
- Ted's new mill goes through the tale (`ShirePlan.mill_stage`): going up from April 3019, finished
  from the harvest (a two-storey brick mill, slate roof, a tall chimney with dark smoke, a sluice of
  foul water into the Water), knocked down in the spring of 3020. Before, it stayed half-built forever.
- Bagshot Row is dug away into a sand and gravel pit from the homecoming (`ShirePlan.row_quarried`):
  the Row's holes (group "bagshot_row" in world/shire.gd) are hidden, raw sand banks and spoil heaps
  stand in their place (`ShireTale._build_quarry`); dug out fresh with the spring 3020 beat. Not while
  old Gamgee's things still wait on his step.
- Bag End's garden is spoiled from the summer of 3019 until the spring of 3020: two plank huts with
  tarred roofs and a rubbish heap west of the door (`ShirePlan.bag_end_huts`, `bag_end_spoiled`).
- The Chief's new houses at Bywater: a mean brick terrace of four by the Road east of the lane, no
  gardens, from the harvest of 3019 until the spring of 3020 (`ShirePlan.chief_row`).
- The Old Grange between Bywater and Hobbiton (`ShirePlan.old_grange`): a long stone barn under
  thatch until June 3019, then three rows of low tarred sheds where it stood, cleared in spring 3020.
- The Chief's gate-house at the Brandywine Bridge: from the harvest of 3019 a new two-storey brick
  house with narrow windows stands in place of the gatekeepers' hut (`ShirePlan.gate_house`), gone
  in the spring of 3020.
- The Shirriff-house at Frogmorton (`ShirePlan.shirriff_house`): the same ugly brick house as the
  Bridge's (`ShireTale._brick_house`), beside the Road at the village's west end, same dates.
- The Water runs foul below the new mill while it stands: a dark scum on the stream for some sixty
  metres from the sluice, fading out (`ShireTale._build_foul_water`, `WorldLayout.water_point`).
- Every window of the Chief's buildings (mill, terrace, gate-house, Shirriff-house) is framed, silled
  and lit at night with the Shire's window glass (`ShireTale._framed`, a rule test).
- Felled trunks and stumps wear real bark laid on in world space (`TreeFactory.cut_bark_material`),
  a rule test over world/.
- 22 Dec 2026 (overnight run, PRs 73-85): places checked against the books and the Shire shown as
  the hobbits find it coming home. Build "dec22" holds all of them.
- Next step: Sharkey at Bag End (3 November 3019) belongs to Frodo and the hero is not there. After
  spring 3020: the healing of the Shire (Sam's planting, the Party Field), or new lands. To be asked. Marcus chose "Ruffians move in (winter 3019)" for the Shire (21 Dec 2026), the way it has
  been built.
- Sam and Rose's wedding (Tale.WEDDING, 1 May 3020; Marcus chose "Finish the tale to the last ship",
  22 Dec): after the saplings Sam asks the hero to carry the wedding things (a cask of ale, a basket
  of loaves, the garland) up from Farmer Cotton's, where Rosie waits (`rosie`, a story person on a
  Bree hobbit-lass's body). Coming to the Party Field in an afternoon brings the first of May: long
  tables round the young mallorn, lanterns on poles, the garland on the tree, Sam and Rose and the
  others among Shire folk. A purse of ten pennies or a toast (quest `the_wedding`, outcomes "gift" and
  "toast"). `ShirePlan.wedding_*`, `ShireTale._build_wedding`, test `test_the_wedding`.
- The year of plenty (Tale.PLENTY, 22 September 3020): after the wedding, coming to Farmer Cotton's
  by day; three baskets of apples into his store (quest `year_of_plenty`, outcome "stored"). Sam's
  young trees along the Bywater lane stand three times as tall from then (`ShirePlan.sapling_scale`).
  Test `test_the_year_of_plenty`.
- The far west (22 Dec 2026): the land is 18.4 x 4.1 km now (x from -10240). The Road runs on from
  Michel Delving over the Far Downs, through a low saddle of the Tower Hills (the three white
  Elf-towers on the crest north of it, `WorldLayout.ELF_TOWERS`) to the Grey Havens at its end
  (`WorldLayout.MITHLOND`). The Gulf of Lhun fills the west (`WorldLayout.coast_x`, `sea_depth`,
  `SEA_LEVEL`); the land eases down to a low shore and shelves under the water; an unseen wall 55 m out
  keeps the hero in the wading shallows. `world/far_west.gd` builds the sea sheet, the wall, the
  towers, the Havens (three stone quays, a sea wall, grey halls with arched windows lit at night, lamps
  on the long quay) and the white ship lofted in code. The old Road's swings keep their places
  (`WorldLayout.OLD_ROAD_START`). Bake: about 30 minutes now. Test `test_the_far_west`.
- The last ship (Tale.FAREWELL 21 September 3021, Tale.HAVENS 29 September 3021): a year after the
  harvest, at Bag End's gate towards evening, Frodo and Sam stand by their ponies; Merry comes with
  Gandalf's word and asks the hero to ride west (quest `the_last_ship`). The ride is taken as a rest
  (8 days, "havens_ride") or walked. On the long quay at the Havens: Frodo, Bilbo, Gandalf, Círdan,
  Elrond, Galadriel, Sam, Merry and Pippin (`HavensPlan.quay_folk`; Círdan and Galadriel are new story
  people on the Elves' bodies). Farewell in words or a taken hand ("farewell"/"silent"); those going
  go aboard and the ship sails out of sight (`HavensPlan.ship_offset`). `world/havens_tale.gd`.
  Test `test_the_last_ship`.
- The ending feast: after the ship, Sam asks the hero home; the ride home (8 days) ends at Bag End's
  gate and the feast page opens (`world/feast_page.gd`): every finished quest's ending, then "What
  became of them" from the hero's choices (`core/ending.gd`). Play goes on afterwards.
  Test `test_the_ending_feast`. Shot args: `--tale=34` (farewell), `--tale=35` (the Havens).
- Next: the first region's tale is complete from Bree to the last ship. Open: Sharkey at Bag End
  (the hero is not there), more side quests in the far west, then the next region (Marcus to choose).
- Build "havens" (22 Dec 2026, PRs 87-89): the wedding, the year of plenty, the far west, the last ship
  and the feast. The pck zip is 519 MB now (the bigger land), over the old 500 MB guide; it uploaded
  and verified, but room may need finding before the next growth.
- Far west side quests (22 Dec 2026 evening, while Marcus picks the next direction; recommended
  "Fill the far west"), `core/far_west_plan.gd`, `world/far_west_tale.gd`:
  - Dwarves on the Far Downs (`dwarf_caravan`): Brokk (a new story person on the road dwarf's body)
    and his companion by a broken cart beside the Road; the brigands' hollow 430 m up in the downs
    (fire, lean-to, tether line, the packs under a tarpaulin); the band comes on near the camp; carry
    the packs back; take 25 pennies or refuse and get an iron ring ("paid"/"token").
  - Wolves under the Towers (`tower_wolves`): the Elf warden at the tall tower's door; the shepherds'
    dry-stone fold on the hills' east slope; at dusk two rushes of wolves; back to the warden for a
    silver leaf-pin or the climb to the top and the view west ("pin"/"looked").
  Tests `test_dwarves_on_the_far_downs`, `test_wolves_under_the_towers`.
- Quest review (22 Dec 2026, night): review and ideas sheet written (links in DECISIONS). Built:
  the cold barrow gold and laying it back; The Ranger's Cache (old watch-tower; Hob's word or the
  Ranger's token for `strider_trust`); Seed for the Sowing gets a fourth way, the Cotton lads'
  fight by the pool ("drawn"). Next per `docs/QUEST_PLAN.md`, waiting on Marcus's card.
- Quest review built in full (23 Dec 2026, Marcus chose "all of it, in the review's order"):
  - New ways out: Seed corn (Cotton lads), Gatherers' Share (Rosie; a watching Gatherer now
    catches you), Bows (Jolly's hay-wain), Bagshot Row (the neighbours stand), Bridge gate
    (Bucklebury Ferry), Word to Buckland (Maggot's dogs).
  - New quests: The Fight at Bree (`core/bree_fight.gd`, `world/bree_fight_tale.gd`; harvest beat,
    from the Green Dragon), A Pony Comes Home (`core/pony_home.gd`, `world/pony_home_tale.gd`),
    Lobelia's Umbrella, The Man Who Wants Out (`core/deserter.gd`; shows at the battle), Robin
    Smallburrow's Feather (the Rules board), Apples in the Night (year of plenty; the deserter
    comes back if refused). Earlier: the cold barrow gold, The Ranger's Cache.
- Far west filled (23 Dec 2026, night; the "what next" card's recommended option):
  - Places: the wilds' rule now scatters cairns, field walls, roofless huts and lean-tos over the
    Far Downs and the Tower Hills; named sites the fallen beacon (a tower ruin on the downs' crest),
    the lonely steading (south of the Road) and the Furrows' farm (`Wilds._farm`: a stone cottage
    under thatch with smoke and lit windows, a walled garden, the wolf-broken byre, the new byre's
    footings of pale beacon stone, a well with a sweep).
  - The Stones of the Beacon (`old_stones`): Goodwife Furrow at the farm, Hending at the beacon with
    a cart of stone; read the carved marker; let him take it, pay 10 pennies for quarry stone, call
    in the fold you held (`tower_wolves`), or tell him of the Rangers (`strider_trust` or the
    Ranger's Cache). The stone stands up again unless taken.
  - The Lad Who Went West (`sea_longing`): Mistress Wellbank at Michel Delving's westmost hole;
    Tolly on the shingle by the shipwrights' slip south of the Havens' quays (a hull on its stocks,
    `FarWestTale._build_slip`); talk him home (he comes back to her door) or ask the shipwright to
    let him work a season.
  - Tests `test_the_far_west_is_lived_in`, `test_the_stones_of_the_beacon`, `test_the_lad_who_went_west`.
- Build "westmarch" (23 Dec 2026, PR 97). The pck zip is 519.1 MB at zip -9 and the shared folder
  refuses files over 500 MiB (524.3 MB): about 5 MB of room left. Zip with -9, and slim the
  textures or split the pck before the land or the people grow again.
- Build slimmed (23 Dec 2026, morning): the people's skin normal maps from the person maker are all
  but flat (under one step in 255), so they import at 256 pixels (was 1024, the hero's 2048). The pck
  went from 671 MB to 595 MB with no visible change; rule in `test_people_textures_are_gpu_compressed`.
  Next places to look if room is needed again: the shared hair pictures are imported lossless
  (10 x 4.2 MB), and each person's body mesh keeps the parts under the clothes.
- The build in two packs (23 Dec 2026): flat skin maps zip to almost nothing, so slimming them barely
  shrank the download. The people (59 models, 357 MB) now ship in `WayfarerArda-people.pck`, exported
  by the "Windows People" preset; the main pck (238 MB) leaves `assets/people/` out. `scenes/boot.tscn`
  (the main scene) loads the people pack from beside the exe, then opens the world. Checked by running
  the exported main pack beside the people pack: the world builds with everyone in it (the log warns
  that the people's UIDs are not in the main pack's cache and falls back to their paths, harmlessly).
  Rule test `test_the_build_ships_in_two_packs`.

## Better graphics, first step: grass and people (23 Dec 2026)
- Grass: every blade stays below 0.45 m (it reached 0.75 m); the far field's big clumps no longer stand
  among the fine blades near the camera; blades have shared corners and end in one point, so all the
  grass is about 1.7 million triangles, down from 3.1. Rules in `test_performance_budgets`.
- People (`make_person.py`, all 55 rebuilt): finer strands gathered to wisps, more and narrower hair
  cards lit like the head they lie on, the hair caps brought to the strands' colour
  (`even_hair.py`), dark shade under beards (`PersonLook.under_beard`), uneven folds in tunics,
  sleeves, breeches, skirts and cloaks, a tunic cut close round the neck with bound edges
  (`TunicBinding`), a fitted shirt collar, a rolled hood.
- Blender in a fresh container: `python3.11 -m venv v && v/bin/pip install bpy==4.5.18`; MPFB2 from
  files.makehumancommunity.org/plugins/mpfb2-latest.zip into
  `~/.config/blender/4.5/extensions/user_default/`, and
  asset_packs/makehuman_system_assets/makehuman_system_assets_cc0.zip into
  `~/.config/blender/4.5/extensions/.user/user_default/mpfb/data/`. A small wrapper sets
  `sys.argv = ["blender", "--", spec, out]`, runs make_person.py and leaves with `os._exit(0)`
  (the module hangs on a normal exit). Fitting the moves takes
  minutes a person: when the body has not changed, build with `"animations": false` (under a minute)
  and take the moves from the old model with `tools/people/graft_moves.py old.glb new.glb`.
- Next on Marcus's list if he likes it: the land (denser grass, flowers, trees), then Bree's houses. (Both done 23 Dec; trees and the speed on his card still open.)

## Saving, the map, a horse, deep water (25 December 2026, morning)
- `core/save_game.gd` (what a save holds, files, versions), `world/save_keeper.gd` (when), `world/title_page.gd` (the first page: go on, new
  tale, other saves), buttons in `world/menu.gd`. `--take=journey:kind` starts from a save; play step `save` writes `play:hand`.
  The bands' fallen are kept (`FightDirector.fallen`), and a clue once looked at (`looked_<key>` flag).
- `core/travels.gd`, `world/map_page.gd`, `shaders/map_sheet.gdshader`, `tools/map/dump_land.gd` and `paint_map.py` (run both after the land,
  the roads or the houses change; the picture is `assets/textures/map/arda_map.jpg`).
- `core/riding.gd`, `world/steed.gd`, `world/saddle.gd`, `world/reins.gd`; the hero's part is under "Riding" in `world/hero.gd`. All riders
  (`world/mounts.gd`) have harness now and sit in the dip of the back. `tools/ride_shot.gd` pictures them.
- `core/waters.gd`: where water stands and how deep.
- Things moved in `_process` (birds, riders, travellers) have physics interpolation off, or they shake.
- Tests: `test_the_game_is_saved`, `test_the_fallen_stay_down`, `test_the_map_and_the_way_back`, `test_a_horse_of_ones_own`,
  `test_deep_water_is_swum`.
- Next: what Marcus picks (his own hero with bag and gear, companions, music, or the next region).
- Hints, keys and nights (25 Dec, morning): `core/hints.gd` + `world/hint_card.gd` (one hint at a time, when it helps), the keys page in
  `world/menu.gd` (H), one theme for all pages (`HudLook.theme`). Night: `shaders/sky.gdshader` `stars`, the afterglow in `sky_colour`,
  the least light in `world/sky_rig.gd`. The sword from the saddle: `Riding.strikes/weight/tramples`, `world/seated_legs.gd`. By eye:
  `tools/ride_shot.gd` (`[frames] [move] [frames of it]`). Playing from the first page: `--title` with `--play`.
- 25 Dec, later: people make room (`core/crowd.gd`), passers on every main street, the view when you fall, a bowstring that takes the
  light. `--play` steps new: `travel id`, `found id x,z`, `hurt n`. The whole game in play needs some 13.8 GB with the software
  renderer: run nothing beside it.
- 25 Dec, noon: swimming (`world/swimming.gd`, `tools/swim_shot.gd` shows the strokes) and thunderstorms (`world/thunder.gd`,
  sounds from `tools/sounds/make_sounds.py ... --made-only --only thunder,swimming`). `--play` steps new: `weather kind`, `strike metres degrees`.
- Rendering techniques and graphics settings (25 Dec): one water shader, camera effects, ray-traced ambient occlusion and the
  Graphics page. All in `docs/GRAPHICS.md`. Tests `test_graphics_choices`, `test_all_water_is_one_kind`, `test_what_rays_meet`.
