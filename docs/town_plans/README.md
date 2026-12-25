# Towns of the first region: how to build them

> For Claude Code, building *Wayfarer: Open World*. Written 24 Dec 2026 from what the user (Vighardt) has asked for
> and the pictures he sent as inspiration. Read this file first, then the town's own file, and look at its plan
> (`plans/<town>.png` to see it, `plans/<town>.svg` for exact positions) before placing a single building.
> If anything here is unclear, or a plan and the books seem to disagree, **ask the user before building** (his
> standing rule).

## What the user wants, in his words and decisions

- Right now the towns are "just buildings randomly placed on a grass field". **That must stop.** Every town is built
  the way a real place grows: from the land, the roads and the water, outward.
- "I want the cities to be as close to how they are in canon as possible." Where the books describe a place, follow
  them exactly. Where they are silent, fill the gaps from real medieval villages and towns, and from how the best
  open-world games build theirs (below).
- Towns are **part of the land**: no loading, no separate map. You see a town from the outside **as it really looks
  from where you stand**, walk to its gate, and walk in only where its gates or lanes really are; hedges, dikes and
  walls stop you elsewhere.
- **Never film imagery.** The films' Bree, Hobbiton and Rivendell are well known: do not copy their shapes, colours or
  buildings. Build from the books' words and real medieval places.
- No churches, chapels, shrines or religious symbols anywhere (there are none in Tolkien). A bell or a moot-house is
  the civic heart instead.
- Everything at **real size**: the land between places is compressed (Skyrim's way), but streets, houses, hedges and
  hills are their true size in metres.

### The user's inspiration pictures (inspiration only, never copied)
He sent two pictures of towns he likes: a **walled town grown over centuries** (streets that wind and fork, houses
packed along the main streets and thinning out behind into gardens, orchards and trees inside the walls, a castle in
one corner, fields and farms outside the gates, roads fanning out into the country), and a **timber-framed town with
blue slate roofs** inside its wall (houses built against the wall, open irregular squares where streets meet, a
market court, gatehouses with towers). Take from them the *feel*: organic streets, varied roofs, density at the centre,
green behind the houses, open places where streets meet, a clear edge between town and country. Do not copy them.

## The plans: how to read them

- Each town has `plans/<town>.svg` (exact, machine-readable) and `plans/<town>.png` (the same, to look at). `tools/` holds the Python scripts that drew them (`python3 tools/bree.py plans` redraws Bree).
- **Units are metres. x runs east, y runs SOUTH (SVG convention), north is up.** The origin (0,0) is the point named
  in the plan's subtitle (for Bree, the Road in front of the Prancing Pony). In a 3D engine with y up and z south,
  map SVG (x, y) → world (x, ground height, y) + the town's position on the land.
- Every element has `data-kind` (stone_house, thatch_house, hobbit_house, timber_house, smial, inn, mill, smithy,
  stable, barn, shed, lodge, elf, road, street, lane, path, hedge, dike, palisade, gate, bridge, water, field, pasture,
  garden, orchard, wood, green, square, yard…). Numbered and lettered things have `data-id` (1, 2, G1, B1, W1, R1…),
  which the town's text refers to.
- Buildings are `<rect>`s with a `transform="translate(x,y) rotate(a)"`: the rectangle's width runs along the
  street, its depth away from it; the **door faces the street** the house stands on. A thin line along the roof shows
  the ridge.
- Hobbit-holes are a round door (`data-kind="smial"`, a small dark-green circle at the door) with a turf mound behind
  it (uphill) and a garden in front (downhill). The door faces the way the mound's open side faces.
- Contour lines give heights in metres above the town's lowest road. **Build the terrain first** and put everything
  on it: houses step up a slope on terraces, never float or sink.
- What the plans fix exactly: the terrain, water, roads and lanes, hedges/dikes/walls and gates, the numbered places,
  and which side of each street houses stand on. **What they show as a pattern:** the individual ordinary houses.
  Keep their number, density, size and arrangement; you may move any one house a few metres to fit your models, but
  never into the middle of nowhere.

## How to build any town (do it in this order)

1. **Terrain.** Shape the hill, dale, bank or scarp from the contours. Towns sit where people would build: on a
   slope above a road, beside a river crossing, under the shelter of a hill. Keep the land's real shapes around them.
2. **Water.** Rivers, brooks, ponds and pools, with banks, reeds, fords and the mill-race.
3. **Roads, in order of size.** The main road through (6–8 m, worn earth or cobbles in towns, ruts and puddles),
   streets (4–5 m), lanes (2.5–4 m), footpaths (1–1.5 m). Roads follow the land: they bend round hills, cross water
   at bridges and fords, climb by turns. Streets meet at forks and widen into small open places, not at grid
   crossings.
4. **The edge.** Hedge, dike, palisade or wall as the text says, with the gates exactly where they are, and the
   country right up to it outside: fields in strips, pastures, orchards, hedgerows, a few farmsteads.
5. **The named places.** Inn, mill, smithy, hall, the great house: at their spots, at their sizes, facing the right way.
6. **The plots.** Along each street, long narrow plots run back from the street (burgage plots, as in real medieval
   towns and KCD2): the house at the street end, then a yard, a shed or byre, a vegetable garden, a fruit tree or two,
   a hedge or fence at the back. Plots are 8–20 m wide and 20–40 m deep.
7. **The houses.** On the plots, fronts and doors on the street, roofs and heights varied, a few set back or turned,
   gaps where a plot is a garden or a paddock. Densest along the main road and round the open places, thinning to
   cottages and gardens at the edges.
8. **The life.** Woodpiles, carts, barrels, washing lines, benches by doors, hens, a dog, a cat on a wall, signs over
   the inn and the smithy, lamps by the gates and the inn door, smoke from chimneys, paths worn across the grass where
   people really walk, mud at the gates. Children by day; lit windows and closed shutters by night.

## Lessons from the games the user loves

- **Skyrim** (Whiterun, Riverwood, Riften): a town is seen from far off and recognised by its silhouette (Dragonsreach
  over Whiterun). The road leads you to one gate, and from the gate one landmark draws the eye. Districts climb in
  levels. **Use:** Bree seen from the Road, its roofs stepping up the hill; Bag End at the top of the Hill; Brandy
  Hall's hundred windows over the River.
- **The Witcher 3** (White Orchard, Velen's villages, Novigrad): villages strung along a road and a river, every house
  with its yard, fence and garden; streets that grew rather than were planned; noticeboards and an inn at the
  crossing; fields and orchards running right up to the houses. **Use:** Combe along its brook, Archet round its green,
  Hobbiton along the Water.
- **Kingdom Come: Deliverance 2** (Kuttenberg, Troskowitz, the villages): real medieval layout: burgage plots behind
  every house, a green or square at the centre, mills on the streams, field strips outside, everything sized as in
  life. **Use:** the plot system above, field strips, true sizes.
- **Baldur's Gate 3** (the Lower City, Rivington): density and height; alleys, stairs and terraces; every building
  has a purpose and someone in it; lots of small things to look at. **Use:** Bree's terraces and stairs up the hill,
  the Pony's yard, the market place in Michel Delving.

## Building styles of the first region

- **Bree-land (Men):** two-storey houses of local stone, some with timber upper floors, steep roofs of slate (and
  thatch on the poorer and older ones), small deep windows, stout doors, chimneys. Walls and garden walls of the same
  stone. The Big Folk's houses look west over the land.
- **Bree-land (hobbits) and the Shire:** **hobbit-holes** dug into banks and hillsides: round doors (often green or
  yellow, painted), round windows in the bank, turf and gardens over and around them, chimneys poking out of the
  grass. **Above-ground hobbit houses** in flat land: long and low, one storey, brick or stone and timber, thatched
  roofs coming low, round or deep-set windows, flowers and vegetable gardens all round. Hedges everywhere, neat lanes,
  orchards. Only Bag End has *the* green round door with a brass knob in the middle.
- **Archet:** houses of timber from the Chetwood, thatched, woodyards and sawpits, smoke of charcoal.
- **Rivendell:** an Elvish house of stone and wood among trees and falling water: deep eaves, long halls, galleries
  and terraces, quiet and old. **Not** the films' look; read the books and build something of its own.

## The towns (each has its own file)

| Town | File | Plan | Size of the plan |
| --- | --- | --- | --- |
| Bree | `bree.md` | `plans/bree.svg/png` | 1.7 × 1.2 km |
| Staddle | `staddle.md` | `staddle.svg/png` | 1.1 × 0.9 km |
| Combe | `combe.md` | `combe.svg/png` | 1.0 × 0.9 km |
| Archet | `archet.md` | `archet.svg/png` | 1.0 × 0.9 km |
| Hobbiton and Bywater | `hobbiton_bywater.md` | `hobbiton_bywater.svg/png` | 2.2 × 1.4 km |
| Michel Delving | `michel_delving.md` | `michel_delving.svg/png` | 1.3 × 1.0 km |
| Buckland: Brandy Hall, Bucklebury, Crickhollow | `buckland.md` | `buckland.svg/png` | 1.7 × 1.2 km |
| Rivendell | `rivendell.md` | `rivendell.svg/png` | 1.4 × 1.0 km |

**Where they lie on the land, roughly** (keep the books' order and directions; the land is compressed, so exact
distances follow the new game's scale): Michel Delving on the White Downs in the west of the Shire; Hobbiton and
Bywater east of it, north of the East Road; Buckland east of the Brandywine beyond the Shire's eastern edge; the
Old Forest east of Buckland behind the High Hay; Bree-land beyond the Barrow-downs to the east, where the Greenway
crosses the East Road: Bree on the west side of Bree-hill, Staddle on its far (south-eastern) side, Combe in a deep
dale a little further east, Archet on the edge of the Chetwood to the north-east; then the Midgewater, Weathertop,
the Lone-lands, the Last Bridge, the Trollshaws and the Ford of Bruinen, with Rivendell hidden in its valley beyond.

## Lone buildings to place between the towns

These stand by themselves in the land, as in the books. Put them in with the towns, on their tracks, with their yards
and fields round them (positions follow the new game's compressed map; keep the directions):

- **Farmer Maggot's farm (Bamfurlong)**, in the Marish, west of the Brandywine and south of the Bucklebury Ferry lane:
  a well-kept farmhouse with barns and outbuildings round a yard, a brick wall and a gate, a lane up to it from the
  causeway road, fields of crops (and mushrooms) and fierce dogs. *(Canon.)*
- **Farmer Cotton's farm**, near Bywater (on the Hobbiton plan, id 11). *(Canon.)*
- **Crickhollow**, beyond Bucklebury (on the Buckland plan, id 5): a low old house alone behind a hedge. *(Canon.)*
- **The Bridge Inn**, at the west end of the Brandywine Bridge on the East Road: an inn with a yard and stables.
  *(Canon.)*
- **The Bucklebury Ferry landings** (on the Buckland plan, F1), each with a stage and a lamp-post, a small shed on the
  east bank. *(Canon ferry; the shed is added.)*
- **The Hay Gate (North-gate)**, where the High Hay meets the Brandywine near the Bridge: a gate in the great hedge
  with a gatehouse beside it. *(Canon gate; keep the house small.)*
- **The Forsaken Inn**, about a day's ride east of Bree on the East Road: the last inn on the Road, lonely and
  run-down, with a yard and stable. *(Named in the books; nothing of its look is told: fill from roadside inns.)*
- **Weathertop (Amon Sûl)**: on the summit, a ring of old stones, the broken remains of a great watchtower, grass
  growing over them; no roof, nobody living there. *(Canon.)*
- **The barrows of the Barrow-downs**: green mounds crowned with standing stones, rings of stones on the hilltops, a
  doorway of stone in some; no houses at all. *(Canon.)*
- **Farmsteads round Bree-land and the Shire**: several more lone farms on the lanes between the towns, each a house,
  a barn, a yard and fields. *(Pattern, not named.)*
- **Huts**: a shepherd's hut on the White Downs and on the hills of Bree-land, a charcoal-burner's or woodsman's hut in
  the Chetwood, a mill on a stream outside a village, a hay barn or sheep-fold out in the fields. *(Pattern, not
  named.)*
- Tom Bombadil's house in the Old Forest is a lone house too: keep it for when the Old Forest is built, and ask the
  user before then.

## Checks to keep (add them as tests)

- Every building has a reason to stand where it is and a way to reach it: a road, lane, track or footpath leads to its
  door. Ordinary town houses stand in the town, on plots along streets (within 40 m of a street, lane or path), never
  alone on the grass.
- **Lone buildings are allowed, and wanted, when they are one of these kinds:** a farmstead, a mill, an inn on the
  road, a ferry landing, a gatehouse, a ruin, or a hut (shepherd's, charcoal-burner's, woodsman's), or a work building
  out in the fields (hay barn, sheep-fold). Each gets a track or path to it and life round it: a yard, fences, a
  woodpile, a garden or its fields. A test lists every building more than 40 m from a street and fails unless its kind
  is one of these.
- Every house's door faces a street, lane or path.
- Every town can be entered only by its gates or lanes as drawn; the hedge, dike or wall has no gaps elsewhere.
- Nothing floats or sinks: every building sits on the terrain, on a terrace where the ground slopes.
- The numbered places exist, at their spots (±10 m), with the right kind.
- No religious buildings or symbols; no film designs.
