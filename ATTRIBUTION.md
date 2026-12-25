# Credits for assets

Every asset in this game is original or used under a licence that allows it. CC0 assets need no
credit, but we list them anyway so their sources are known.

## Poly Haven (CC0) — https://polyhaven.com

Textures (`assets/textures/`): leafy_grass, forest_leaves_03, forrest_ground_01, rocky_terrain_02, brown_mud_02,
muddy_tracks, stacked_stone_wall, thatch_roof_angled, roof_slates_02, plastered_wall_02,
oak_wood_planks, pine_bark, bark_brown_02; dressed_stone is sandstone_cracks made grey. (stacked_stone_wall and oak_wood_planks recoloured.)

Models (`assets/models/`): nettle_plant, boulder_01,
rock_moss_set_01, rock_moss_set_02, tree_stump_01, dead_tree_trunk, wooden_barrels_01,
barrel_03, wooden_crate_01, stone_fire_pit. (The stones, stump and log are thinned: `tools/bake_light_models.gd`.)

Furniture and household things for the insides (`world/furniture.gd`; stained, and the finest thinned): WoodenTable_01,
painted_wooden_table, round_wooden_table_01, painted_wooden_bench, painted_wooden_chair_01, wooden_stool_01,
Rockingchair_01, GothicBed_01, painted_wooden_cabinet, painted_wooden_cabinet_02, GothicCommode_01, wooden_bookshelf_worn,
spinning_wheel_01, wine_barrel_01, painted_wooden_shelves, ceramic_pot, ceramic_vase_02, wooden_bowl_01, wooden_bowl_02,
carved_wooden_plate, wooden_spoon, wooden_cutting_board, wooden_candlestick, wicker_basket_01, wicker_basket_02,
wooden_bucket_01, brass_pot_01, brass_pan_01, wooden_lantern_01, food_apple_01, food_pears_asian_01, yellow_onion.

Fabric and leather textures for clothes (`assets/textures/`): rough_linen, poly_wool_herringbone,
wool_boucle, brown_leather, fabric_leather_02.

## MakeHuman (CC0) — http://www.makehumancommunity.org

People (`assets/people/`) are generated with MPFB2 (the MakeHuman add-on for Blender) and the
MakeHuman system assets: base body, skins, eyes, eyebrows, eyelashes, teeth and hair. MakeHuman's
exported models and its system assets are CC0. Builder script: `tools/people/make_person.py`.

## Grab3D (CC0) — https://grab3d.com/models/animals/wolf/

The wolf (`assets/creatures/wolf.glb`) is Grab3D's "Wolf" model, CC0 1.0. Grab3D says it is
AI-assisted: the base mesh and textures were made with an image-to-3D tool (Meshy) and then cleaned
up and textured in Blender. If a store asks about AI-generated content (Steam does), this asset
counts as AI-assisted. We thinned it, rigged it and gave it moves made in code
(`tools/creatures/make_wolf.py`); the fur shells are ours (`shaders/fur_shell.gdshader`).

## Carnegie Mellon University motion capture

Animations (`assets/mocap/`, retargeted by `tools/people/retarget.py`) come from the CMU Graphics
Lab Motion Capture Database, http://mocap.cs.cmu.edu, in the Motionbuilder-friendly BVH
conversion by Bruce Hahne. "The data used in this project was obtained from mocap.cs.cmu.edu.
The database was created with funding from NSF EIA-0196217." CMU allows free use, including in
commercial products. Clips: 77_02 (idle), 35_01 (walk), 02_03 (jog), 16_45 (run), 143_01 (sprint),
136_09 (crouched walk), 13_11 (jump), 91_59 (stagger), 90_16 (fall). The sword moves (guard, blows,
block, dodge, flinch) are posed by hand in `tools/people/fight_moves.py`.

## Made in code for this game

Terrain, trees and their leaves, grass, sky, clouds, the buildings of Bree and the sword.

## Grab3D (CC0) — https://grab3d.com/models/animals/arabian-horse/

The ponies (`assets/creatures/pony.glb`) are Grab3D's rigged "Arabian Horse" (CC0 1.0), with its
own skeleton and moves (idle, walk, canter, run, jump). Like the wolf, Grab3D says its models are
AI-assisted (image-to-3D, then cleaned up in Blender), so this asset counts as AI-assisted too. We
thinned it to 30k triangles and scaled it to a pony (`tools/creatures/make_pony.py`, `world/pony.gd`).

## Grab3D (CC0) — https://grab3d.com/models/animals/ (farm animals, wild animals and birds)

The hens, sheep, cows, dogs, cats, pigs, goats, donkeys and hedgehogs of the towns and farms, the foxes, hares
(their "rabbit"), squirrels, badgers and otters of the wilds, and the crows, robins (their "bird"), ducks,
swans and owls (`assets/creatures/hen.glb`, `sheep.glb`, `cow.glb`, `dog.glb`, `cat.glb`, `pig.glb`, `goat.glb`,
`donkey.glb`, `hedgehog.glb`, `fox.glb`, `hare.glb`, `squirrel.glb`, `badger.glb`, `otter.glb`, `crow.glb`,
`robin.glb`, `duck.glb`, `swan.glb`, `owl.glb`) are Grab3D's models, CC0 1.0, given here with thanks. Grab3D
says its models are AI-assisted. Made into light closed skins with `tools/creatures/make_smooth.py`, those
with bones thinned with `make_beast.py`; their coats' colours are tinted in the game. The birds on the wing
are our own, made in code (`world/bird_mesh.gd`).

## Grab3D (CC0) — https://grab3d.com/models/animals/red-deer-stag/ and https://grab3d.com/models/animals/wild-boar/

The deer (`assets/creatures/deer.glb`) and the boar (`assets/creatures/boar.glb`) are Grab3D's
rigged "Red Deer Stag" and "Wild Boar" (CC0 1.0), with their own skeletons and moves. They are
thinned and some moves dropped by `tools/creatures/make_beast.py`. CC0 asks for no credit; it is
given here with thanks. Grab3D says its models are AI-assisted (image-to-3D, then cleaned up in
Blender), so these count as AI-assisted too.

## Sounds
- Steps, blows, blades, doors, coins, pages and leather: Kenney (kenney.nl), "Impact Sounds" and "RPG Audio", CC0,
  taken from the Godot ports github.com/Boyquotes/kenney-impact-sounds-for-godot and kenney-rpg-audio-for-godot (CC0).
- Wind, rain, water, fire, crickets, birds, wolves, hooves, the bowstring and the blade in the air: made in
  `tools/sounds/make_sounds.py`.
