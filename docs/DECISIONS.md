# Decisions

What was decided and why. Newest first.

## 19 Dec 2026 — realistic people (Marcus)
- Marcus wants the hero and all people and creatures much more realistic, never cartoonish.
- People are made with **MakeHuman (CC0)** by Claude: bodies, faces and skins generated in code
  (MPFB2 data + MakeHuman system assets, both CC0), every person different, light enough for crowds.
  MetaHuman was offered (near film-grade, made by hand in Unreal) and not chosen for now.
- Creatures: realistic CC0/CC-BY models chosen one by one, checked against the books, shown to Marcus.
- Stage 2 is built first with a stand-in figure; the realistic hero replaces it (done 19 Dec).
- Animations are real motion capture (CMU), retargeted in Blender. Collar bones, spine, neck and
  fingers keep MakeHuman's own shape and take only the capture's movement (otherwise shoulders shrug).
- Each clip is played at the speed that keeps the feet in pace with the ground (core/gait.gd).
  Sneaking is 1.3 m/s (was 1.9) to fit the crouched walk. Sprint stays 7.5 m/s (Marcus found 5.5
  too slow) and plays a real sprint capture (CMU 143_01); the run is CMU 16_45 (arms swing fore and aft).
- Limbs take only the capture's direction, keeping MakeHuman's own twist; hands keep MakeHuman's
  relaxed pose (the capture turned the palms up).
- Idle is a relaxed standing capture (CMU 77_02); fingers rest gently curled (Marcus).
- Townsfolk of Bree are Men and hobbits, as in the books; hobbits about 1.05 m, barefoot, curly
  brown hair. Crowd models use smaller textures (1k skin and hair) to keep the game small.
- Long hair and skirts hang on spring bones (Godot SpringBoneSimulator3D): they bounce, sway and
  trail behind; legs, chest and head push them. Skirts keep part of their leg weights and flare
  toward the hem so legs stay inside. Hair keeps full-size textures with strand highlights (Marcus).
- First person is true first person (Marcus): the camera is at the hero's eyes, the head is hidden,
  and looking down shows the body, arms and legs.
- Clothes are cut from MakeHuman's helper meshes in code (tunic, breeches, boots, belt), with
  Poly Haven fabrics tinted per person in the game (world/person_look.gd).

## 19 Dec 2026 — the new game's foundations (Marcus)
- **Name:** Wayfarer: Arda. Repo `mar23-commits/wayfarer-arda`, private.
- **Engine:** Godot (Marcus). Claude explained that Godot's web export only allows its simplest
  renderer; Marcus chose a **Windows desktop game with the Forward+ renderer** for the best look.
- **Phones:** PC only for now; phones keep the old browser game, which stays live.
- **Releases:** Claude merges each release PR itself once the tests pass.
- **First region:** about Skyrim's size, the Shire to Rivendell; the Road from Hobbiton to
  Rivendell takes about 45–60 minutes to walk.
- **Borders:** the Skyrim way — one continuous land framed by natural edges (mountains, sea, deep
  rivers), a soft "no further" only at the very rim.
- **Interiors:** houses, inns and halls are entered by a door into a separate inside (Skyrim's way).
  Caves and dungeons the same.
- **Day length:** about 30 minutes of real time for a day and night.
- **Sound effects:** yes, a small set for fighting and movement.
- **Old content:** carry over the old game's stories, people, lore and canon checks; rework
  anything that depends on squares, turns or the old mechanics.
- **Carried-over ideas (spec section 13):** no order yet; Claude proposes one before stage 7.
- **Ripped game meshes:** not used (e.g. SkyMeshGLTF converts Skyrim's own copyrighted models).
  Realistic CC0 sources instead: Poly Haven, MakeHuman, Sketchfab CC0/CC-BY.

## 19 Dec 2026 — performance (after Marcus saw 6 fps)
- Graphics quality levels Low / Medium / High / Ultra, cycled with F5 and saved. Medium is the
  default: no SDFGI, smaller volumetric fog, 4096 shadows, FSR 2 upscaling from 77%.
- Leaves come from a leaf atlas drawn once at start, not drawn per pixel.
- Grass is thinner (about 390k blades in all) and its order shuffled so Low thins it evenly.
- A test guards these budgets (`test_performance_budgets`).
- On Marcus's PC, High runs well and Ultra lags a little (19 Dec). His saved setting is High.

## Stage 1 choices made by Claude (tell Marcus; change if he prefers)
- The test land is 4 x 4 km of Bree-land with natural fells at the rim.
- Trees are made in code (oak, ash, Scots pine) because Poly Haven's scanned trees have millions
  of polygons, far too heavy for an open world.
- The stage-1 walker is a simple explorer (WASD, mouse look, F to fly). The full hero controller
  comes in stage 2.

## Stage 3 — fighting (19 Dec 2026)
- Foes first: brigands, then wolves (Marcus said "go on" to the recommended option).
- Sword moves are posed by hand: CMU's swordplay clips looked like crouched fencing drills.
- Wolves: Grab3D's detailed CC0 wolf (AI-assisted origin, disclosed in ATTRIBUTION), rigged and
  animated by us (Marcus's choice over a self-made or simpler game-ready wolf).
- Wolves den west of the start, brigands east toward Bree, so each can be met on its own.

## Joints must make anatomical sense (Marcus, 19 Dec 2026)
- Rule: elbows and knees are hinges (bend one way, within a range, never sideways); a wolf's
  elbow points back, its wrist folds back, its stifle points forward and its hock back, and
  neither stifle nor hock ever locks straight. Wrists, ankles, necks turn only so far.
- The rule lives in `core/anatomy.gd`; `test_joints_bend_anatomically` samples every move of
  every model. People: `tools/people/limbs.py` makes every elbow and knee a true hinge (the upper
  bone turns about its length, smoothly, so a bend is always a flexion), forearms turn
  (pronation) before the wrist bends. Wolves: legs are solved by hand in `make_wolf.py`.
- `tools/joint_report.gd` lists any joint out of range, clip by clip.

## Stage 4 — bow, sneaking and arts (19-20 Dec 2026)
- Marcus chose quiet, book-like arts paid with Spirit: a healing song, a fire-art, a cry that
  scares beasts, a hush for sneaking. No flashy spells.
- Arts are data (`Arts.ARTS`, `Arts.DEFAULT_SLOTS`), so new ones go in without new code paths.
- B switches between sword and bow; R puts the weapon away.
- Fires cannot be lit in town (Bree).

## Stage 5 — E to use, talk and the HUD (20 Dec 2026, Claude's choices while Marcus slept)
- The HUD follows option B from the design canvas. Breath and Health fade out when full and
  calm (spec: nothing on screen the player does not need); the hotkey row stays.
- No font files: the HUD asks the system for Garamond, Georgia or Palatino (Windows has them),
  so no font licence is needed.
- A page (talk, menu) hides the HUD and stops time. Esc or E on the talk page says goodbye.
- Townsfolk talk is original writing about what is really in the game (brigands, wolves).

## Chapter 1 (20 Dec 2026)
- Marcus chose: begin with the old game's Bree tales, reworked for the open world.
- Ulbert's intimidation option has a visible threshold, not a roll: it shows once you have cut
  down one of his men.
- Quest and talk content is data (conditions and effects), as in the old game.
- Step 2 (Claude's choices while Marcus slept, to be checked by him):
  - The Pony's common room is the first inside. Insides are data (`core/inside_plan.gd`) built
    deep under their house (`InsidePlan.DEPTH`); going in hides the land and switches the sky to
    indoor light. Barliman, Wat, Nob and Strider are inside; Barliman stands behind the bar.
  - Nobody sits yet (no sitting moves): Strider stands in the dim corner by the hearth.
  - The Squint-eyed Man starts with Nob (as in the plan); overhearing needs night and sneaking,
    no dice. Ferny's house is the house nearest the South-gate, with a hedge at the garden's foot.
  - Ponies off the Tether: Brannock (from the old game's ending text) has a new stable shed on a
    free plot between the Pony and the South-gate; the notice is on a post by the Pony's door
    (Bree has no Moot Hall yet). The thieves camp on the south-west edge of the Chetwood.
  - The ponies are Grab3D's CC0 rigged Arabian horse scaled to 1.25 m (a bay and a grey). Its
    own walk and canter were checked on clip sheets for the joints (knees bend back, hocks
    forward); a horse anatomy table for the joint report is still to come.
- Step 3 (Claude's choices while Marcus slept):
  - Archet lies north of Bree-hill on the Chetwood's edge, Staddle on the hill's south-east slope
    above the Road (`core/village_plan.gd`); small, unwalled, thatched, one storey.
  - The Wolves at Archet keeps the old game's story: two rushes, a great warg leading the second
    (a wolf 1.35x the size, twice the health), then three things to see. Nat shoots at the wolves
    with his bow while you hold; he cannot be hurt yet (no allies in the fight system).
  - "Nat takes the road with you" is an ending flag for now: companions wait for Marcus's answer
    on the plan's companion question.
- Step 4 (Claude's choices while Marcus slept; the start date is on a card for Marcus):
  - The hero comes to Bree on 25 September (`core/canon_days.gd`); the 30-minute day keeps
    running and the main tale's moments come on their day: riders at the gate on the 28th, four
    hobbits on the 29th at dusk, the raid in the small hours of 30 September (corrected from 1 October to match the Tale of Years), the hobbits leaving
    with Strider at mid-morning.
  - The Riders are never seen up close in chapter 1: at dusk at the West-gate a black horse
    stands far down the Road for a few seconds and is gone.
  - The hobbits' own lines are new writing; nothing is quoted from the books.
  - Mr Underhill's quest from the old game (the night in the parlour) is left out of this
    chapter's six; it can come in later.
- Build size (Claude, 20 Dec 2026): textures of people are imported GPU-compressed (VRAM,
  normal maps as normal maps) and the land's roughness maps are capped at 1024 px. The zip went
  from 530 MB to 410 MB, under the shared folder's 500 MB limit. A test checks every people
  texture import; after building a new person, set `compress/mode=2` in its `.import` files.
- Overnight polish (Claude, 20 Dec 2026, while Marcus slept):
  - The ponies' front knees (carpus) bowed forward up to 24 degrees in the source walk and run,
    which a horse's knee cannot do. `make_pony.py` keeps them within 5 degrees of straight and
    folds them back instead; `Anatomy.HORSE_HINGES` (stifles, hocks, elbows, knees, fetlocks) is
    in the joint test with the people and the wolf.
  - Barliman is older and stouter: story people can carry extra MakeHuman targets (belly, waist,
    neck) in `make_townsfolk.py`.
  - Nat can be hurt at the Archet farm: wolves may go for an ally standing nearer than the hero
    (`core/prey.gd`: one wolf on him at a time, no flitting between targets). Brought down, Nat lies
    wounded until the rush is over and then gets up (flag `nat_wounded`); he never dies in
    chapter 1, so the quest's endings are unchanged.
- Hunting and the hearth (Marcus chose it after chapter 1, 20 Dec 2026; design as posted to him):
  - Red deer on the open land, wild boar in the Chetwood (`core/quarry.gd`); never in or near Bree,
    the villages, the Road, the camps or the wolf den. Herds come into the world near the hero
    and a hunted herd is thinner until the next day.
  - Beasts scent you all round (sneaking shortens it); deer always run; a boar charges when it is
    hurt or you come within 4 m, gores, backs off, and runs once badly hurt.
  - Downed beasts lie on their side (the sources' death and leap moves broke the joint rules, so
    they were dropped); E dresses them for meat and a hide. E at any fire or hearth cooks all raw
    meat; Q eats the best meal: it heals and leaves you fed (breath comes back 1.6x) for minutes.
  - Models: Grab3D's rigged red deer stag and wild boar (CC0). No rigged CC0 hare yet: hares wait.
- The land east (Marcus chose it, 20 Dec 2026): the land grows to 8 x 4 km, east to the Last
  Bridge, at the scale agreed for the Road (about 3 km from Bree to Weathertop, 5 km to the Last
  Bridge). Weathertop is bare and steep with a ring of stones on its flat crown; the Midgewater
  lies north-east of the Chetwood's end; the Forsaken Inn is a ruin by the Road. Finer terrain
  detail streams round the camera so the land can keep growing chapter by chapter.
- The tale waits for the player (Marcus, 20 Dec 2026): time does not move the main story on; it
  moves only when the player does. Dates matter little; the calendar shows the canon day of each
  story moment, and never runs past the next one on its own.
- The world follows canon geography (Marcus, 20 Dec 2026): hills, rivers, downs and woods where
  the books put them, and no mountains where there are none. The Road is a medieval road: winding,
  rutted, uneven, grass-grown out in the empty lands.
- The grey rider in person (20 Dec 2026, recommended on a card, Marcus's answer pending): Gandalf
  comes to the Pony on 30 September and the hero may talk with him by the fire. The hero never
  takes a canon hero's place: Gandalf follows the hobbits himself; the hero only tells or keeps back
  what they saw. If Marcus picks "only heard of", Gandalf leaves before the hero arrives and Barliman
  carries the same talk.
- People in much more detail (Marcus, 20 Dec 2026: "Characters and people need to be much more
  detailed"). Marcus chose on a card: three passes, one build each: faces and skin;
  layered clothes and gear; strand hair and beards. Skin detail is made in our own tools (CC0).
- People, passes 2 and 3 (Marcus, 20 Dec 2026: "go ahead with the next two phases and the next step
  together"). Cloth, hair, eyes and teeth use shared pictures laid on in Godot, so the build stays
  under the shared folder's 500 MB per file; only skin maps are per person. Cloaks are part of each
  person's model, made from their own body.
- The Midgewater (20 Dec 2026, with passes 2 and 3): Cobb Fenn, the lamp keeper, is our own (not in
  the books) and never meets the hobbits on page; he only saw them go by. The hero follows two days
  behind, so the canon party is never met in the marsh.
- Weathertop, 3 October (Marcus: "Go ahead", 20 Dec 2026): the hero sees the flashes only from far
  off and comes to the crown the morning after, when it is over. The marked stone cannot be taken
  or moved, because the Ranger reads it on the 6th in the books.
- People look different (Marcus, 20 Dec 2026, evening): every person their own face, body, hair,
  facial hair and complexion; canon people as the books describe them; Bob the ostler a hobbit.
- The night of 6 October at Weathertop: the hero only watches from off the hill; a dread holds
  them back from the dell. Frodo's wounding is not shown up close and nothing of the camp is
  changed.
- The Last Bridge, 11 October (20 Dec 2026, following Marcus's "go ahead with the steps"): the
  hero only watches. Glorfindel is shown as the books describe him but never named on screen; he
  drives the three riders west and follows them, as he says in the books. The beryl stays on the
  bridge for the Ranger to find on the 13th; the hero cannot take it.
- Two sources of dread at once (Weathertop and the bridge) each keep their own value; the hero is
  held by the strongest, so one never clears the other.
- 13 October and the Trollshaws (21 Dec 2026, night, following "go ahead with the steps"): the
  hero sees the party cross the bridge only from afar and never joins them; the Ranger takes up
  the stone. The hero reaches the stone trolls days behind the party. The trolls are stone from
  the start (no living trolls here, as in the books at this time).
- The land was made 2 km wider to the east (to x = 8192) for the Trollshaws, the Ford and
  Rivendell. The Trollshaws' hills are rounded, not ridged crags.
- The Ford of Bruinen, 20 October (21 Dec 2026, night): the hero watches from the west bank and
  never takes part; Frodo crosses alone on the Elf's white horse (the horse is unnamed in game).
- Rivendell (21 Dec 2026, night): the hero comes as a guest of the house and its gardens after the
  Ford (the recommended choice while Marcus's answer is pending). The Elves are unnamed people of
  the house; Elrond and the canon heroes are not met here yet.
- The Council of Elrond (21 Dec 2026, night): the hero is never at it and is kept to the gardens
  by an Elf of the house. Bilbo talks with the hero as a host to a guest from Bree. Boromir is
  drawn beardless; Gimli's eyes and the Dwarves' clothes are our own choice (the books say little).
  Elrond's hair is darker than the other Elves' ("raven" tint).
- The winter in Rivendell (21 Dec 2026, night): the two months between the Council and the
  Company's leaving pass as a rest the hero chooses (the Elf of the house offers it), so the tale
  still waits on the hero. The hero only watches the Company go and never joins it.
- Builds: from the Council build on, the Windows build ships as two zips (the exe, and the .pck)
  to stay under the 500 MB file limit. Unzip both into one folder.
- The Shire and the west (21 Dec 2026, Marcus): built next, at the same scale as the east (about
  32 m to the books' mile): Hobbiton about 100 miles west of Bree, the Brandywine Bridge about 50.
  The Barrow-downs moved east to lie between the Old Forest and Bree, as in the books. The High Hay
  has one gate into the Old Forest. Old builds deleted (kept the newest two), Marcus's choice.
- The Shire's villages (21 Dec 2026): Bag End, the Green Dragon, the Floating Log, the mill, the
  Town Hole, Brandy Hall and the ferry are where the books put them, drawn our own way. The Shire's
  townsfolk are made-up hobbits of old Shire families (Puddifoot, Greenhand, Hornblower, Noakes);
  no hobbit from the books is met there yet. What they say fits the autumn of the story (Frodo
  sold Bag End and went to Buckland; riders in black asked for Baggins; Lotho buying land).
- Size budget (21 Dec 2026): the game-data zip must stay under 500 MB. Only the ground keeps 2048
  normal maps; walls, roofs, wood, bark and cloth use 1024, teeth 512 (test
  `test_textures_keep_to_their_budget`). Unused skin pictures left from older builds are deleted.
  The Shire build's data zip is 497 MB, so the next big addition needs more savings first.
- The Shire's tale (Marcus chose "Ruffians move in (winter 3019)" on 21 Dec 2026):
  in January 3019 the Chief's Men gather in the Shire; the hero helps in small ways and never ends
  their hold. Bill Ferny and the squint-eyed southerner gathering for Lotho is our own story (the
  books have them go off with the ruffians); after the new year Ferny is gone from Bree. The
  landlord of the Green Dragon and the young Took are our own, unnamed in the books. Sharkey is
  not named before the autumn of 3019.
- The Thain's Bounds (21 Dec 2026, Marcus's chosen option): the
  hero stands one night's watch with the young Took on the bounds of Tookland, 2 February 3019. The
  Tooks holding the Green Hill Country against the Chief's Men, with bows, is from the books; this
  night, the stone and the four Men are our own. The Men are beaten off or bluffed, never ended:
  the rest of the Shire stays in their hold until November. The Chief's Men reuse the brigand
  models (foes, as before with the pony thieves and Ferny's friends).
- Hobbit-hole windows (21 Dec 2026): every window sits on a stone front or in the hill's face,
  never on a door, and the great fronts are mirrored about the middle. A rule test checks every
  hole, so a new hole cannot break it.
- The Lockholes (21 Dec 2026, same option): Will Whitfoot shut in the Lockholes is from the books,
  which do not give the day; we put it in February 3019. The hero gets food to him but cannot free
  him (he is freed in November); he refuses to come out so the Men will not punish Michel Delving.
  He is only a voice and a face behind the grating (no model). The guard, the basket and the
  Green Dragon's part are our own.
- The barrow with the fallen door-stone (21 Dec 2026, our own): Nob's tale now leads somewhere. It is
  not the barrow the four hobbits were taken to, and no wight is seen or fought: only a cold, a
  glimmer and a voice with no words. Taking the gold is allowed and costs only bad dreams. Barrows
  are entered by day only.
- The gate on the Brandywine Bridge (21 Dec 2026, same option): the books have the Men's gate on
  the Bridge by November 3019 without a date; we build it after the Lockholes (February). The
  hero gets through, but the gate stands.
- Word to Buckland (21 Dec 2026, same option): Tookland and Buckland holding out is from the books;
  the Thain's letter, Maggot carrying it and the watchers on his lane are our own.
- Seed for the Sowing (21 Dec 2026, same option): the Men's sheds and their "gathering and sharing"
  are from the books; the seed corn, the shed by Bywater's pool, its guard and the date (20 March
  3019) are our own. The hero gets the seed out (unseen while the guard sleeps, bought, or fought);
  the Men's hold stands.
- The Shirriffs and the Rules (21 Dec 2026, Marcus's pick on the card): Lotho's Shirriffs, their
  feathered caps and the Chief's Rules are from the books; this stop at Frogmorton on 6 April 3019,
  the wording of the Rules and the three Shirriffs (unnamed) are our own. The Shirriffs are hobbits
  and are never fought: the hero talks them round, pays a fine, or walks past.
- Houses (21 Dec 2026): Men's houses in Bree, Archet and Combe; hobbits' lower cottages in the
  Shire, Buckland and Staddle (Staddle is a hobbit village in the books). Doors and shutters are
  painted in plain country colours; no house is built from another game's models.
- The old mill's stone (21 Dec 2026, Marcus: "go ahead with both"): Lotho pulling down the old mill
  at Hobbiton for a bigger new one, and Ted Sandyman working it, are from the books (which give no
  day); we put the building in April 3019, with the new mill beside the old one (the old one still
  stands for now). The date-stone, the names on it, the landlord's grandfather and Ted's are our own.
  Ted is a hobbit and is never fought.
- Bridges (21 Dec 2026): stone road bridges have their arches over the water only, with solid
  approach walls over dry land, so no arch is half buried in a bank (rule in `StoneBridge.build`).
- Bagshot Row (21 Dec 2026, Marcus "continue"; card option 1 of 3): the Row dug away for a sand-pit
  and the Gaffer turned out to one of the new houses are from the books (no day given); the date
  (20 June 3019, empty by Midsummer), the foreman, the handcart and the three endings are our own.
  The Gaffer always ends up out of Number Three (or out by autumn if the foreman is paid), as in
  the books. His words are our own.
- The wilds (21 Dec 2026, Marcus: more ruins and shacks so the wilds seem less empty): ruins of the
  old North-kingdom on hills and in the Trollshaws, and fallen farms, fit the books (the land east
  of Bree was once settled and is empty now); the particular places, the woodcutter and the
  shepherd are our own. Nothing is placed in the Old Forest or on the Barrow-downs (another thread's
  work), nor west of the Brandywine (the Shire has its own villages).
- One way for each kind of thing (21 Dec 2026, Marcus: fixes carry through the game): built meshes
  are finished by MeshKit, thatch comes from Roofing, stone road bridges from StoneBridge; each with
  a rule test that scans world/ so a new builder cannot go round it.
- The woodcutter (Hob Thistlewood) and the shepherd (Tam) are our own, Men of Bree-land.

- Travellers on the Road (21 Dec 2026, Marcus "continue", from the ideas list): dwarves walking the
  East Road to and from the Blue Mountains are from the books; these parties, the peddler and the
  wandering Ranger are our own, and none is a named character.

## The old bridge (21 Dec 2026)
- Marcus: "Continue". The last idea from the wilds list: an older bridge, broken, in the Hoarwell
  south of the Last Bridge. Wild sites keep out of rivers by rule; `WildPlaces.IN_WATER` names the
  only exception, and the test holds it to standing in the river, well away from the Road.

## The Gatherers' Share (21 Dec 2026)
- Marcus: "continue building the game until tomorrow 15.00". Next Shire beat after Bagshot Row:
  the harvest, 24 August 3019, at Farmer Cotton's in Bywater. Same shape as the earlier Shire
  beats (three endings: quiet, paid, fought); no Sharkey yet.

## Bows for Bywater (22 Dec 2026, overnight)
- Next beat, 12 October 3019: the Tooks' old bows hidden at Farmer Cotton's, so that Bywater has
  arms when the hobbits come home. No Sharkey in the landlord's words (the rule test holds that
  for the whole landlord dialogue); he speaks of "one over the Chief that nobody's seen".

## The Shire rises (22 Dec 2026, overnight)
- Asked Marcus with a card (homecoming and battle as two beats, the battle only, or later); built
  the recommended one while waiting: two beats, and the hero holds the Road from Waymeet behind
  the hobbits, as the spec says. The lane fight itself is never shown with the hero in it.

## Number Three (22 Dec 2026, overnight)
- After the battle: the spring of 3020 and old Gamgee home to a rebuilt Number Three, a payoff for
  the Bagshot Row quest. Sam gives the quest (not yet married: "Rosie Cotton", not "my Rose").
- Buildings as the books have them (22 Dec 2026, from Marcus's ask to check that places look right):
  Crickhollow is old-fashioned, wide and low with a turf roof, round windows and a round door, not a
  thatched cottage; Staddle, where most of Bree-land's hobbits live, gets hobbit-holes in its slope, and Bree's own
  hobbits get holes up the hill above the Big Folk's houses.
- The Party Tree (22 Dec 2026): the books do not date its felling; we fell it with Bagshot Row's
  emptying (June 3019), so it lies dead in the field on the homecoming, as the hobbits find it. The
  young mallorn shows from 6 April 3020 (Sam plants the nut that spring; the books say it sprouts then).
- Ted's new mill (22 Dec 2026): finished from the harvest beat (August 3019), so it stands smoking
  when the hobbits come home, as the book has it; knocked down with the spring 3020 beat.
- Bagshot Row (22 Dec 2026): a quarry from the homecoming to the spring 3020 beat, as the hobbits
  find it; kept standing while the June quest to carry off the Gaffer's things is still open.
- The Shire under Sharkey, as the hobbits find it (22 Dec 2026): Bag End's garden spoiled with huts
  (from June 3019) a row of ugly brick houses by the Road at Bywater (from the harvest), and the Old Grange pulled
  down for rows of tarred sheds (from June 3019); all
  cleared with the spring 3020 beat, as the hobbits pull them down.
- Finish the tale to the last ship (Marcus, 22 Dec 2026, card): after the healing year, add the land
  west of the Shire to the Grey Havens, the ride with Frodo in 3021, and the ending feast, before any
  new region.
- The healing year (22 Dec 2026): Sam and Rose's wedding on 1 May 3020 in the Party Field (the hero
  carries the wedding things and gives a gift or a toast); the year of plenty at the harvest of 3020
  (Farmer Cotton's apples; Sam's lane trees grown past the hedges). Rosie is a story person on a Bree
  hobbit-lass's body (no new person can be made here without Blender).
- The far west (22 Dec 2026): the land grows 4 km west (MIN.x -10240). The Road runs on from
  Michel Delving over the Far Downs and through a saddle of the Tower Hills (three white Elf-towers on
  the crest north of it, the middle one tallest) to the Grey Havens at its end on the Gulf of Lhun.
  The sea fills the western edge; the hero can wade the shallows to an unseen wall 55 m out. The
  Havens: three stone quays, a sea wall, grey halls with arched windows, and a white ship at the long
  quay (our own plain design, not any film's).
- The last ship (22 Dec 2026): the hero is not let into Frodo's secret; Merry brings Gandalf's word
  the evening Frodo and Sam ride out, and asks the hero to ride west with him and Pippin, as the book
  has them ride. The ride can be taken as a rest (8 days) or walked. On the quay the hero says
  farewell (or only takes Frodo's hand); the ship sails out of sight. Galadriel and Círdan are drawn
  on the Elves' bodies with their own colours. All their words are our own.
- The ending feast (22 Dec 2026): after the Havens, Sam asks the hero home; a week on there is a
  supper in the Party Field, where every finished quest's ending is read back and "What became of
  them" follows from the hero's choices (core/ending.gd). Play goes on afterwards.
- 22 Dec 2026: while the "what next" card waits, filled the far west with side quests (the
  recommended option). Dwarves on the Far Downs (a robbed Dwarf caravan, brigands in the downs) and
  Wolves under the Towers (an unnamed Elf warden, not a canon figure; the hero holds a shepherds'
  fold at dusk). Rewards stay small: pennies or a token, a leaf-pin or the view west. Build "farwest".
- 22 Dec 2026, quest review (Marcus asked to check the quests against the story and the world,
  looking to Skyrim, the Witcher games and Baldur's Gate 3 for how quests work). Review doc:
  https://claude.ai/artifact/DyEaP4WqxntWDZXyyFg5Gs; ideas sheet for later stories:
  https://claude.ai/artifact/93KY8v83yYCe4Dv8PjEiD7 (copy of the plan in `docs/QUEST_PLAN.md`).
  Built first (step 1, "make old choices matter"): the barrow gold stays cold at night (health_max
  80) until laid back at the fallen door-stone (outcome recast to "given_back", new `recast`
  effect); The Ranger's Cache at the old watch-tower, reached by Hob's word or by a Ranger's token
  at the Pony for those who told Strider about Ferny. Rule test: `"not": true` only with a flag.
  The rest waits on Marcus's card (all / fixes only / new quests only / comments first).
- 23 Dec 2026: Marcus picked "all of it, in the review's order". Decided while building:
  - Robin Smallburrow is still a Shirriff in November 3019 in the book, so he does not quit: his
    quest is the Rules board at Frogmorton (torn down or written on, by night).
  - Lobelia always ends up in the Lockholes (as in the book); the choice is how. Her release and
    her giving Bag End back come as an echo after the battle.
  - Bill Ferny is never in the Fight at Bree (he is still in Bree when the four come home). The
    five Bree dead are named by Barliman in our own words.
  - The quest-giver spread is met by the new givers (Robin, Lobelia, the deserter, Rosie, Jolly,
    the neighbours) rather than moving the landlord's existing quests, which would have meant
    reworking their beats.
  - "Sharkey" is not named before the autumn of 3019.
- 23 Dec 2026 (night): Marcus said "continue" with the "what next" card still open; built its
  recommended option, "Fill the far west". Decided while building:
  - The wilds' rule for ruins, cairns, walls and huts now covers the far west too (west of
    x = -5700), kept off the shore, the Road, the Havens, the Elf-towers and the far west's story
    places (`WildPlaces.in_far_west`, `_far_wild`).
  - The Westmarch shepherds who keep the fold below the towers are hobbits (the Furrows), living
    just outside the Shire's border before the Westmarch was given to it.
  - The Elves' ships are not for a Shire lad: Tolly can only go home or work a season at the
    slip. His quest is open from the start until the year of the last ship.
  - The beacon's carved stone is a watchman's marker of the old kingdom; telling Hending about
    the Rangers needs `strider_trust` or the Ranger's Cache done (old choices matter again).
- 23 Dec 2026: the Windows download is three zips (exe, main pck, people pck), unzipped into one
  folder, so every file stays under the shared folder's 500 MiB limit with room to grow.
- 23 Dec 2026 (graphics): Marcus asked for better graphics and chose **people first**, before the land
  and Bree. The light is fine as it is: only cheap changes there. He finds the grass too tall in
  places and wants it lighter to run. His card: GTX 1080 Max-Q (laptop, 8 GB), so High is the level
  to get right and Ultra already lags a little.
- 23 Dec 2026 (faces): Marcus liked the new hair and clothes ("Nice. Carry on with the game"). Next
  came the faces: more natural features for everyone, as a rule, while each person stays their own.
  After that the look of the land, then Bree's houses.
- 23 Dec 2026 (land): grass blades and the ground share one colour (`shaders/meadow.gdshaderinc`),
  greener or yellower from place to place and with the season; both sides of blades and leaves are
  lit alike. The near field is denser over a smaller circle, the far one sparser with broader
  blades, and there are wild flowers from April to October, all within 1.7 million triangles
  (a test holds it). The ground shader reads only the layers that show. The Road is grey-brown.
  Tune with `tools/land_shot.gd` (the bare land in under a minute).
- 23 Dec 2026 (houses): Marcus could not try the build yet and said "carry on with the game", so Bree's
  houses came next, at a modest cost until he has measured High on his card. Decided while building:
  - The stone wall and oak plank pictures themselves were recoloured (`tools/textures/recolour.py`),
    so every wall and beam in the world is weathered stone and old oak, not brick red and orange.
  - One mesh and the same few materials per settlement; each house's own shade, damp foot and moss
    are vertex colours. Ridges sag, thatch has a cut ridge, gables are built of the wall's stuff.
  - Ivy, weeds, barrels, crates and firewood are apart, drawn from near by and left out on Low.
  - The Prancing Pony has a jettied timber top floor and a hood over its door.
- 23 Dec 2026 (hedges): every hedge (Bree's, the High Hay, the bounds, the Bywater lane, Ferny's garden)
  is grown by `world/hedge.gd`: a solid leafy body with sprays on it, in 40 m lengths, the sprays
  drawn to 170 m. Bree's hedge can still be walked through, as before; the High Hay cannot.
- 24 Dec 2026 (trees): Marcus saw leaves floating beside the trees and asked for saplings, young and old
  trees if that is lighter to draw. Every leaf now hangs on a drawn twig and every twig is rooted on a
  limb; trees have four ages (`TreeFactory.Age`), young at a wood's edge, old in its heart, lone field
  trees mostly grown or old. The Chetwood's heart costs under half the triangles it did. Saplings can be
  walked through and are not drawn far off.
- 24 Dec 2026 (forest floor; the coordinator's go-ahead, easy to change): the woods' ground is fallen
  leaves with patches of moss, twigs and thin grass (Poly Haven forest_leaves_03, forrest_ground_01), not
  gravel. Ferns are a field round the camera like the grass, in drifts, only drawn near a wood; hazel
  bushes are made in code. Scanned stones, stumps and logs are always thinned before use: the Chetwood's
  heart had 3.7 million triangles of them and of bushes, and now has 0.14 million.
- 24 Dec 2026 (towns): Marcus found Bree "a couple of houses randomly placed on a grass-field", gave plans
  of eight towns to follow, scaled to the game, the largest to feel like those of Kingdom Come 2 and The
  Witcher 3. Bree first. Checked against the books: the plans agree with them. Decided while building:
  - Bree is built at the plan's full size, with the book's "some hundred stone houses" (125) rather than a
    city's number: it feels large by its size, its full rows along the streets, sheds, yards, walls,
    gardens and orchards.
  - The Road is graded through the town and every house stands on ground levelled for it; the Pony's yard
    is cut into the hill, as the book has it.
  - Bree's hedge is solid now: one goes in and out by the gates (or over the open hill side, as drawn).
  - Archet, Staddle, Combe, the Forsaken Inn and two camps moved a little to make room.
  - 28 people are about in Bree by day (the 12 models in each other's clothes), on the lanes too.
  - Staddle, Combe and Archet are drawn together to 0.6 of the plans' length, because the villages lie nearer
    each other in the game; houses, plots and lanes keep their true size, so the rows are as close as drawn.
    Archet has 60 timber houses, Combe 40 of stone and thatch, Staddle 65 hobbit-holes and the plan's five cottages.
  - Staddle has some more cottages round its green (`round_green`), which the plan leaves open: the green was a bare field.
  - Archet's palisade is on the plan but in no book, and the plan says to ask: left out until Marcus says.
  - Combe's lane to the Road, and the lanes from Staddle to Combe and from Archet to the Greenway, are ours.
- 24 Dec 2026 (light woods): trees are drawn in three ways (`world/flora.gd`): whole within 95 m, lighter
  to 520 m, a trunk and a few sprays beyond, with shadows always from a lighter tree. Deep in the Chetwood
  a view went from 47 to 9 million triangles and looks the same. The cells round the camera are drawn in
  64 m tiles, made as one comes near. `Scatter.cell` asks its slow questions last: the land is planted
  several times faster, with every tree where it was.

## 24 December 2026 (living towns)
- Marcus: Bree, Staddle, Combe and Archet look good; build the rest. "Make sure the cities doesn't seem empty. NPCs should have a schedule and be seen doing different things."
- Everyone has a home, a trade near it, a meal at noon, an evening (the inn, a bench, a talk) and a bed. The days are worked out ahead (baked), walks and all, so playing costs little: only those within 170 m are there in the flesh.
- The moves of work are made in code over each person's own idle and walk (no new captures, no new model files, so the people pack is unchanged). They must pass the same joint rules as all moves.
- Outdoor evenings end by about eight: it is dark by seven in the story's autumn.

## 24 December 2026 (Hobbiton, Bywater, Michel Delving)
- Drawn together to 0.62 of the plans; the half mile of fields between Hobbiton and Bywater is left out.
- Bagshot Row is three holes, as the plan has it (it was four). The Old Grange, the new mill, the seed shed and Farmer Cotton's
  stand at fixed places so the tale of the Scouring still fits.
- The plan asks whether the Mathom-house is a hall or a hole: built as a long timber hall until Marcus says otherwise.
- Hobbit houses have round windows, and the Shire's gardens and fields have hedges where Bree-land has walls and rails.

## 24 December 2026 (Buckland)
- Buckland was 190 m wide, too narrow for the plan, so the High Hay and the Old Forest's edge moved 200 m east (the Forest is a little
  narrower for it). The plan is drawn together to 0.28 from west to east and 0.62 from north to south.
- Brandy Hall is a front of 88 m (the plan's is 300) with its three doors, 100 windows in three rows that step back up the hill, and gardens open to the river.
- Crickhollow moved to a lane of its own by the Hay, east of the road.
- Nobody is given work, a garden or a home that no way leads to; the old folk choose their benches first.

## 24 December 2026 (Rivendell)
- The plan's river runs east to west; the game's valley runs north to south, so the plan is turned with the house, which still looks
  over the river. Drawn together to 0.62.
- The house stands 12 m above the river (it was 7) on a longer shelf. The great hall with its porch is as it was, because the tale's
  scenes are set there; ranges, wings, a second porch, stables, a smithy, a guest-house and a store stand round it.
- The winding path comes down the western side from the moor in seven turns. The way along the valley's floor from the Ford stays.
- 24 Elves live there by day and night. They smoke no pipes, and go by one (made-up) name.

## 24 December 2026 (between the towns)
- Ten lone farms on tracks off the Road, three hay barns, a shepherd's hut on the White Downs and a charcoal-burner's hut in the
  Chetwood stand where a search found level, open land. Hobbits keep those of the Shire.
- Frogmorton, Stock, Tuckborough and Bamfurlong have no plan of Marcus's: their cottages stay where the tale has them, and lanes,
  gardens, barns and fields were laid round them.
- The Bridge Inn is pulled down while the Chief's Men hold the Shire, and stands again when it is put right, as in the book.
- Hens, dogs, cats, sheep and cows live in the towns and on the farms, but not in Rivendell. They are made only near the player.
- No children yet: the people models are grown folk, and shrunk ones would look wrong. (Later the same day: made as true children, see below.)
- The High Hay runs on from its north corner to the Brandywine, 5.5 m high, so Buckland is entered from the north only by its gate.
- No table, stall, bench or anvil stands in a street of any town, and the great Road counts as a street where it passes one.

## 24 December 2026 (birds, wild animals, yards and children)
- Marcus: birds in the sky and about the wilds, more kinds of wild animals, and more life and detail in the towns.
- Birds follow the season: swallows from April to September, geese and starling flocks from September to March; owls by night only.
- The small beasts keep to their own country and hours. Hedgehogs, squirrels, badgers and otters are not hunted and give nothing.
- Children are true children's bodies (MakeHuman's own age setting), two of Men and two hobbits, in other clothes for more of them.
  At most 14 in a town, always in company, home before dark. They cannot be fought.
- Things by the houses never stand in a doorway, a street or a garden bed. The towns have a lamp every 34 m where people live, villages half as many.
- Rivendell has no farm gear, street lamps, farm animals or children.

## 25 December 2026 (natural people, filled plots, insides, weather)
- Marcus: nobody may look unnatural (the man with the sack, the hero's stance and swaying); small paths to every house and farm;
  the plots by the houses filled with what they would have; after that, eight hours of what the game needs most.
- Standing and walking are steadied for everyone by one rule (`world/steady.gd`), cloaks and skirts hang from the shoulders and the
  knee, and arms bend only as arms do. New people must be put through `cloak_drape.py` and
  `cloak_weights.py` after they are built.
- Every house, hobbit-hole and farm with folk in it can be entered, by a door into a separate inside. Barred from 22 to 6; an empty one
  is locked. The folk in the room are those who are at home at that hour.
- The six inns besides the Pony have a common room, a keeper and the evening's guests, and are open till midnight. In the year of the
  Chief's Rules the Shire's inns have no guests, and from the homecoming until the spring of 3020 they are nailed up. The tale's
  landlord of the Green Dragon stands behind his bar when one goes in.
- Weather follows the book on the tale's own days and the season on others. It is for looking at: it changes only shooting (rain and mist
  make every arrow stray), and those without work go indoors from the rain.
- The HUD and pages keep the same share of the view on every screen (`HudLook.scale_for`), drawn for 1080 lines.
- Every picture is packed for the graphics card with smaller copies (a test checks it).
- **Saves** (`core/save_game.gd`, `world/save_keeper.gd`): JSON with a version; `up_to_date` is where old saves are brought forward, so a
  change to what a save holds needs a step there. Each journey has two, one the game writes (every three minutes, soon after a quest
  moves, on leaving) and one by hand. Never in a fight or a talk; saved inside a house, one is put on its doorstep. The world is always
  built from the state, never from the save's own picture of it, so a new event in the tale must be able to start from its flags alone
  (`Story._restore` holds the few that cannot). Going to another tale starts the game anew: two lands at once do not fit in memory.
- **The map** (M, `world/map_page.gd`): our own land painted by our own tool (`tools/map`), bare where the hero has not been. One goes back
  on foot, or in the saddle, to places already found, to the very spot where they were found, and the walk's hours pass; the tale's
  date waits as always. No food is asked for yet. Towns not yet seen show as a "?".
- **After a fall** the hero wakes eight hours later, a little hurt, by the nearest place with folk that they know (it was the start of
  the game, wherever they fell). Nothing is lost.
- **Riding**: a cob from Brannock for 30 pennies. E mounts and gets down, V whistles, W canters, Shift gallops, Ctrl holds it to a walk.
  Fighting from the saddle: see below. Saddle, cloth and headstall are cut from the horse's own mesh (`world/saddle.gd`).
- **Deep water** turned the hero back at the chest at first; now they swim (see Swimming below).
- **Horses' tails and riders' cloaks** (25 Dec 2026): `world/tail_carriage.gd` lets every horse's tail down from its model's arch; A rider's cloak lies over the horse's back as cloth (`world/outfit.gd`). A whistled horse stops within `Riding.WAITS`/`NEAR`, and E mounts it from there without turning the view to it (`Usable.cone`).
- **The first page's picture** is our own: the Prancing Pony at sunset, taken with `tools/land_shot.gd` (160,60 looking 60,-10, 17:24).
- **Hints, not a manual** (25 Dec 2026): `core/hints.gd` holds each hint, the facts it waits for and when it is learnt; `world/hint_card.gd` shows it at the left. Kept with the player's settings, not the save. All the keys are on the page H opens (and the menu's Keys). Esc opens the menu at once.
- **Dusk and night**: an afterglow after sunset, stars first when the sun is 5 degrees down, all of them in full dark; the ground always has a little light (`world/sky_rig.gd`), tested for every half hour.
- **From the saddle** (25 Dec 2026): sword only, one quick blow to either side (2.5 m, not over the tail), up to 1.9 times as heavy at a gallop; a horse at 6 m/s or more knocks alerted foes down. `world/seated_legs.gd` holds hips and legs in the saddle through any standing move. The bow needs both hands on foot.
- **Dry ground has almost no sheen** (`shaders/terrain.gdshader`): 0.03 on turf, 0.1 on bare earth; only wet ground shines.
- **People make room** (25 Dec 2026): anyone on foot steps to the side for the hero and for the horse (`Crowd.aside`), and the hero is led round those who sit or work (`Crowd.clear_of`), so nobody is walked through.
- **The main streets are never empty by day**: a trade "passer" (`DayPlan._passing`) walks end to end of the longest street with a basket, a sack, a tool or empty hands.
- **When you fall** the view comes down and looks at you where you lie, in first person as well (`Hero.FALLEN_*`).
- Nothing on a person is unshaded: the bowstring is a thin cord that takes the light, so it does not glow by night.
- **The fallen lie on the ground** (`world/lying.gd`): the falling move carries the hips a foot too low, so the whole body is lifted until its lowest part rests, and turned flat to the slope underfoot. For the hero, foes and friends alike.
- **A town is under way when you come to it**: after a load, a sleep or the map, people are set anywhere on their round, walks included (`TownLife._settle`), not all at their stops.
- **Swimming** (25 Dec 2026, asked for by Marcus): over the neck the hero swims (`core/waters.gd` rules, `world/swimming.gd` body, rings, splashes). W swims, Shift swims harder; it costs Breath, lying still wins it back, and only swimming on with none left drowns you. Hands are free: no blows, bow or arts in the water. Foes and wolves stop at the edge. The strokes are our own moves in `world/work_moves.gd` ("swim", "tread"). Swimming the Brandywine is a fourth way past the Chief's gate on the Bridge.
- **Thunder** (25 Dec 2026, asked for by Marcus): a new weather, "storm", in the hot months now and then, some in autumn, hardly any in winter, and never on a day the tale tells of. `world/thunder.gd`: flashes light cloud and land, bolts reach the ground, the thunder follows by the distance (340 m a second). At most two gentle flickers a stroke and at least five seconds between strokes. Y changes the weather by hand, for trying things out.
- **A sheathed sword** hangs with its point behind the leg (it stuck out in front).
- **Your own hero** (25 Dec 2026, asked for by Marcus): made at the start of every new tale, and changed later from the menu. The face and body are looks only: they change no strength, speed or talk (people and calling do: see Peoples). All sliders at rest are the hero as modelled. Skins are those of the game's grown people, never a child's.
- **Loose clothes are real cloth** (25 Dec 2026): no point of a skirt or cloak may be inside a limb, for anyone, in any move. It is worked out beside the game and only near the camera.
- **Hair and soft bodies** (25 Dec 2026): long hair, braids and tails swing and lie on the back. Loose long hair goes with a cloak cut without a hood. Grown women's chests move a little (at most 2 cm, `Sway.MOST`), always clothed; children and men not at all.
- **Peoples** (25 Dec 2026): a hero can be a Man, a hobbit, a Dwarf or an Elf, chosen only as a tale begins. Each has its own size, Health, Breath and Spirit and one gift. Hobbits go barefoot and, like Elves, have no beards. All peoples can play all of the tale; folk greet each as what they are, and no talk may name what a hero may not have (boots, height, a beard).
- **Callings**: seven (Wanderer, Warrior, Hunter, Ranger, Loremaster, Minstrel, Smith). Two or three skills begin higher and train half as fast again, with a little gear. Nothing is closed to anyone.
- **Skills**: eight, trained by use, 0 to 100, with a small steady gain and four rungs (25, 50, 75, 100) that are all shown beforehand on the skills page. No levels, no points to spend, no dice.
- **Foes harden** a little with the hero, up to a bit over twice the Health and just under twice the harm for a master of everything.
- **Gear**: blade, bow, shield, head, body, arms, keepsake. Nothing wears out. Weight counts only for mail (it costs Breath, is heard, and drags in water). Armour never turns more than 55 parts in a hundred. The last blade and bow cannot be taken off or sold.
- **Trading**: prices are by one rule (`core/traders.gd`), asked for and given are both shown, and no one can earn by buying and selling back. Speech betters prices; its third rung opens what is under the board.
- **The fallen can be searched** once; wolves are skinned. The same foe always has the same things.
- **Talks that ask Speech** show the number they ask, greyed until it is reached.
- **Friends who walk along** (25 Dec 2026, asked for by Marcus): five invented people (`core/fellows.gd`): Nat Rushlight, Sorrel Brockhouse,
  Hannar, Saerwen and Thavrel. At most two at once, so that a fight can still be read. Each has an errand of their own
  (`core/fellows_book.gd`) with two or three ends; their company is worth a small gain, twice that once the errand is done. They never die:
  struck down, they get up when the fight is over. They harden with the hero and wear what you give them. None takes part in the great tale.
- **G** sends friends at the foe you look at; with no foe about it bids them wait or come. Everything else is said by talking to them.
- **Wolves lose heart by their own pack's losses** and a rush is over when each is down or has run off (one that ran off used to hold up the tale).
- **Orcs, wargs and trolls** (25 Dec 2026, asked for by Marcus): only in the empty lands east of the Weather Hills, only by night, and always well off
  the Road, so that nobody meets a troll by accident. Which haunts are out is settled by the day; one you clear is quiet for six nights. Orcs are
  weaker in the sun and small ones run when most are down; a troll sweeps at everyone before him, does not reel from ordinary heavy blows, and
  turns to stone when the sun finds him (and stays standing there while you are about).
- **Under the Keep** (25 Dec 2026): the first deep dungeon, optional, below the ruined keep in the Trollshaws. Three parts: a fight in the cellars,
  a flooded cistern whose three wheels must be turned in an order that is written down there, and a troll in the great hall, who can be fought or
  tricked into the daylight. Those you beat stay beaten; you can walk out at any time when no foe is within reach.
