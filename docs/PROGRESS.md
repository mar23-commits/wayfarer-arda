# Where the missing parts stand

Marcus asked (25 December 2026) for all the missing parts of the game. This page says what is done and what is next, so that the
work can be taken up again at any point. Branch: `claude/project-thread-fhkz6i`. Graphics techniques and their settings are another
piece of work, on its own branch.

## Done
1. **The rest of the hero** (25 Dec): peoples, callings, skills, gear, bag, trading, spoils, talks that ask a skill.

2. **Friends who walk along** (25 Dec): five of them, their errands, orders (G and talk), gear, fighting. Romance and family come later.

3. **More foes and a deep dungeon** (25 Dec): orcs, wargs and trolls by night in the east, and the deep places under the ruined keep.

## Next, in this order
4. Living quests: couriers' letters, and the hope of each land rising and falling.
5. Crafting, guilds, and Amon Tirn (keep and town).
6. Music and spoken voices.
7. Other regions, last and by far the largest.

## How the hero works (for whoever goes on with it)
- `core/skills.gd` (skills, rungs, callings, peoples), `core/gear.gd` (everything one can carry), `core/prowess.gd` (what it all comes
  to: every number the world uses for the hero is read from there), `core/traders.gd` (shops and prices), `core/spoils.gd`.
- What the hero is, knows and wears stands in `QuestState` (people, calling, skills, worn, items) and is saved (save version 2).
  After any change: `hero.refresh()`. A deed teaches through `hero.learn(skill, Skills.LEARN.x)`.
- Quest data: conditions `{skill, min}`, `{people}`, `{calling}`, `{wears}`; effects `{learn, points}`, `{trade: shop}`; an option's
  `asks: ["speech", 25]` is shown and greyed until one is up to it; `always` on a dialogue is offered wherever one could say goodbye.
- Looks: `world/gear_look.gd` dresses anyone in gear; `world/kin_shape.gd` builds the small peoples; `world/grip.gd` closes hands.
  Barefoot heroes use `assets/people/pieces/bare_{man,woman}.glb` (made by `make_person.py` from `specs/bare_*.json`, pictures
  taken out) and `assets/people/looks/bare_*.res` (`make_morphs.py`, then `tools/bake_looks.gd`).
- Pages: `world/open_page.gd` is the base; `bag_page.gd` (I, Tab), `skills_page.gd` (K), `trade_page.gd`.
- Pictures: `tools/look_shot.gd` (heroes, with `"worn"`, `"drawn"`, `"bow_out"`), `tools/page_shot.gd` (the pages).

## How the friends work
- `core/fellows.gd` (who, rules, boons), `core/fellows_book.gd` (errands, talk, places, bands, remarks; merged into `QuestBook`'s
  `QUESTS`, `DIALOGUES` and `TRIGGERS`), `world/follower.gd` (one body), `world/fellows_tale.gd` (homes, orders, errands in the world),
  `world/fellow_bars.gd`, `world/fellow_gear_page.gd`. In the tale: `QuestState.fellows`; condition `{fellow, is}`, `{room}`; effect `{fellow, do}`.
- They walk in the hero's own steps (`Follower.path`), so they need no pathfinding; left over 60 m behind they come round out of sight.
- `FightDirector`: every foe picks the hero or a friend (`Prey`), each friend has turns of their own (`allies[i].turns`).

## How the new foes and the deep work
- `core/foe_kinds.gd`: every number of a kind (health, reach, how often a great blow, what the sun does); `world/foe.gd` is the one body.
  `assets/people/orcs.json` lists their models. Wargs are `Wolf.make_warg()`.
- `core/night_bands.gd` (haunts, which nights, quiet after being cleared) and `world/night_tale.gd` (puts them in the world and out).
- `core/deep_plan.gd` is the whole dungeon as rectangles, pillars and lists; `world/deep.gd` builds it from those. `core/deep_floor.gd` is
  the ground for foes and friends there: walls (`within`), sight (`sees`), the way round corners (`way`). Another dungeon: another plan.
  Its tale: `core/deep_book.gd`.
- Steps for `world/play_through.gd`: `band <haunt> 9`, `rouse`, `health 900`, `deep x,z lookx,lookz`.
- A new person's pictures need the import settings of an old one (`*.import`, the part after `[params]`): `test_people_textures_are_gpu_compressed`.

## Trying things out quickly
- `tools/yard.tscn` is a small world with the land, the tale and the ruins but no towns; it stands in half a minute headless:
  `godot --headless --fixed-fps 60 --path . res://tools/yard.tscn -- --shot=/tmp/y.png --play=steps.txt` (steps: `world/play_through.gd`;
  `do [effects]` and `who` are made for it). With `xvfb-run` it takes pictures too.
