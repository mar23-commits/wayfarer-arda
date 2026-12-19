# Wayfarer: Open World — the game spec

> Written 19 Dec 2026 from everything the user (Vighardt) and Claude agreed over about seven weeks of building the
> first game (repo `vighardt/Wayfarer`, live at https://wayfarer.yybcbz9hsb.workers.dev). The user is starting a
> **new game** in Claude Code, which cannot see those conversations. This file is the source of truth for what the
> user wants. Read all of it before writing code, and read it again before each big step.

---

## 0. How to work with this user (read first)

1. **The standing rule (user, 10 Dec): whenever you are uncertain about anything, in any task, ask the user what
   they prefer before building it.** Use the AskUserQuestion tool with clear options, and put a recommended option
   first. Never pick on the user's behalf when you are unsure. Section 15 lists the questions that are already open.
2. **For big changes, make sure you know exactly what the user wants before you build** (user, 19 Dec: "I want us to
   make the correct things in as few tries as possible, so when we make big changes, make sure you know what I want,
   ask me if necessary"). Ask the questions in one or two rounds, then summarise the plan back before you start.
3. **A fix applies everywhere.** When the user reports a problem with one thing, fix every case of that kind in the
   whole game, as a rule plus a test, not a one-off patch. Every kind of fault the user has had to report gets an
   automatic test so it can never come back.
4. **Build in stages and send each one to the user to try.** The user plays on a PC and on a phone, explores
   everything, and reports back. Keep each stage playable.
5. **Save work often.** Push the work branch at each step, and keep `docs/STATUS.md` (what exists and what is next)
   and `docs/DECISIONS.md` (what was decided and why) up to date at the end of every working session, so a session
   that runs out of context loses nothing.
6. **Language:** the user writes in English or Danish. Answer in the language of the message.
7. **When the user leaves a choice to you,** pick what follows from their recent requests and say what you picked.
8. **Credit and licences:** use only assets you are allowed to use (CC0 first; CC-BY with a credit line in
   `ATTRIBUTION.md`). Never copy another game's art, models, music or map drawings.

---

## 1. The vision in a paragraph

A **Lord of the Rings role-playing game in one seamless open world**, played behind the hero's shoulder or in first
person, **moving and fighting like Skyrim**, with **quests that feel like Skyrim, The Witcher 3 and Kingdom Come:
Deliverance 2**, and graphics **as close to Skyrim as we can get** (realistic, never cartoony).
**The story is set during the books' War of the Ring (3018–3019).** The hero is an ordinary person of that time who
lives through the war alongside the great story — meeting its people at their moments, helping at the edges — but
never in place of its heroes (Frodo, Aragorn and the rest still do what they do in the books).
Canon never changes. Everything looks the way the books describe it. The user's favourite games for feel:
**Skyrim, The Witcher 3, KCD2**; for building: **Manor Lords, Foundation, Farthest Frontier**; for a life before the
story: **Bannerlord**.

---

## 2. Rules for the content (never break these)

- **Canon never changes.** Canon outcomes are fixed. The player's choices change *how* things happen around the great
  story, never *what* the great story does.
- **The hero runs beside canon, never in place of the heroes.** The hero never joins the Fellowship, never meets
  Gollum, never takes a canon kill. Where a canon hero strikes the blow, the hero clears the way. The Scouring of the
  Shire belongs to the hobbits (the hero holds the Road behind them). Canon moments are *scenes the player takes part
  in beside the heroes*.
- **Never quote Tolkien's text. Never use film imagery** (no film designs, costumes, faces, music or shots). Write
  every line of dialogue and description originally. Events and details stay as close to the books as possible; only
  the sentences are new.
- **Invented people never bear canon names**, nor the name of another person already in the game. Plain names like
  Tom or Rose and old family surnames are allowed. (The old repo has a canon-name list, `src/content/canon_names.ts`,
  and a test, `tests/invented_names.test.ts`: reuse them.)
- **No religious symbols or buildings.** There are no churches or shrines in Tolkien; graves carry no religious
  symbols. A town's civic bell is fine.
- **Accuracy to the books:** places look as described; the books' weather on their days; inscriptions in their own
  tongues; townsfolk speak in their people's manner; realm banners as the books give them; each land's own plants and
  trees; houses shaped by their people (hobbit-holes, Dwarf halls are big pillared halls, Rohan's halls, Gondor's
  stone); the sun rises and sets by the month; the moon on the books' count (full on 8 March 3019); orcs weaken in
  bright sun (not the Uruk-hai, and not under the murk); trolls turn to stone in open daylight; Black Riders can only
  be driven off, never destroyed by ordinary blades.
- **Creatures look as close to the books' descriptions as possible** (user, 19 Dec). Monsters from outside Tolkien
  (Norse, Slavic, Celtic and old English folk-tales, never another game's inventions) may appear **only** in optional
  deep dungeons that have nothing to do with the story.
- **Each person, people and beast appears only where the books put it.** The great ones (Smaug, the Eagles, Balrogs,
  Ents) stand apart and are not fought unless canon has them fought.
- **Everything looks like what it is**, in every picture and model.
- **No trademarked Tolkien names in the game's title** (trademark caution). The working title is "Wayfarer".

---

## 3. Platform and technology

- **A browser game, PC first.** Built with **three.js**, vendored into the repo (no npm dependency needed). Use the
  **WebGPU renderer** where available, with WebGL2 as the fallback. The first game is a PWA that installs to the home
  screen; keep that.
- **Phones:** in the old game the user chose that phones keep taps and turns while computers get the Skyrim controls.
  For the new game, ask the user (see section 15) whether phones get a lighter version with on-screen controls, or
  stay with the old game.
- **Tooling the old game used:** Bun to build and test, TypeScript, no npm dependencies (in Claude's cloud workspace
  the npm registry is blocked, so check whether that is still so before planning on packages). Game rules in a core
  folder with **no DOM access**, so they are testable headless; content as **data**, separate from the engine.
- **Hosting:** the old game is served by Cloudflare Workers from the committed `dist/` folder. Every release must
  rebuild and commit `dist/`, or it never reaches the player. Ask the user whether the new game gets its own repo and
  Worker (likely yes) and its name.
- **Saves:** IndexedDB with versioned JSON, migrations so old saves always keep loading, and a backup file the player
  can download. Player profiles (the user's is Vighardt), each with several journeys.
- **Releases:** merge each release yourself via a pull request once the tests pass (that was the arrangement in the
  old repo; confirm it for the new one).

---

## 4. The world

### One seamless open world
- **The whole land is one area, streamed in around the player, with no loading between regions** (user, 19 Dec:
  "everything is rendered in one area, which is the whole world map").
- **Borders the Skyrim way** (the user asked Claude to choose; Claude chose this — confirm with the user once): one continuous land with
  **natural edges**, such as mountains you cannot climb, the sea and deep rivers. Only at the very edge does a soft
  "you can go no further" stop you. Not the Witcher 3's separate regions, not KCD2's separate maps. Eriador suits
  this: the Blue Mountains, the Misty Mountains and the sea frame it.
- **Scale:** Middle-earth at true size is far too big, so the land is **compressed the way Skyrim compresses**: real
  places in the right directions and order, closer together. Start with **one region about Skyrim's size: the Shire to
  Rivendell** (the Shire, Buckland, the Old Forest, the Barrow-downs, Bree-land, the Midgewater, Weathertop and the
  Weather Hills, the Lone-lands, the Trollshaws, the Ford of Bruinen, Rivendell). Later stages, in the order the user
  chose for the first game: (2) the Misty Mountains, the Anduin vales and Mirkwood; (3) Rohan and Gondor; (4) the
  east and Mordor. Confirm the exact size and walking times with the user (section 15).
- **Towns are real places in the landscape.** You see a town from the outside **as it would really look from where
  you stand**: walls, roofs, smoke, towers, a hill like Bree-hill with the Road bending round it. You walk in through
  its gates where its gates really are; walls, hedges and dikes stop you elsewhere. Layouts as close to canon as
  possible (Bree's West-gate and South-gate; Hobbiton's Hill and the Water; Bywater's pool; Michel Delving; Buckland
  and Brandy Hall; Rivendell's valley; Fornost). Fill the gaps from real medieval and fantasy towns.
- **Filled like Skyrim and the Witcher,** so leaving the road is worth it: ruins, barrows, caves, bandit farms,
  ruffians' holds, orc camps, hermits, woodcutters, ferries and tolls, hunting grounds, herbs, "something to find".
  Roads are fairly safe; the wild is riskier, changing with the story's year and each land's hope (section 6).
- **Interiors:** ask the user (section 15). The old decision was that only caves, cellars, dungeons and floors above
  or below ground open places of their own. The new game's ideal is everything in one world.
- **Quick travel** exists between places you have visited (it cost world time and food in the old game: about 20
  miles a day on foot, 40 riding, a day's food a day). Unseen land is hidden on the map; places you have only heard of
  show as "?".

### Time, light and weather
- **Two clocks.** The **story's date** moves only with the main quests: nothing in the great story happens by itself
  while you wander, and waiting three days changes nothing in the tale. The **world's clock** runs all the time, so
  day turns to night (in the old game a day and night took about 15–20 minutes of play; confirm for the new game).
  The game shows day or night and the season, not exact dates. Seasons and weather follow the story.
- Shopkeepers go home at night and nothing can be bought or sold; inns and halls stay open.
- **Weather is mostly for looking at**: it changes only shooting (rain, snow, fog and wind spoil aim), for everyone.
- Real light: dawn and dusk colours, moonlit nights, stars, mist at dawn, rain, snow, storms with lightning, fog.

---

## 5. The story

- **The main tale: the War of the Ring, 3018–3019**, as the user mostly plays it. It starts in Bree-land and grows
  outwards with the regions. The hero takes part in the books' moments beside the heroes: the Riders in Bree-land,
  Strider at the Pony, the inn raid, Gandalf's night in Bree, the Rangers' watch, Weathertop, the Ford, the war coming
  south and east, the Scouring, and on to the last ship (29 Sept 3021), with play allowed to continue afterwards.
- **The ending** is a feast where every finished quest's ending is read back, and "What became of them" tells how
  each land and person fared from your choices.
- **The Ring's pull:** where the Ring is day by day; near it a weak heart is drawn. From 25 March 3019 the Shadow lifts.
- **The war months in Eriador:** handcart folk on the Greenway from mid-November 3018; the Rangers stretched thin
  after Halbarad rides south (February 3019); street life quiet in burning or ruined towns.
- The first game also had 29 other tales in 8 sagas (the Elder Days to the Fourth Age), a villain's tale from the
  orcs' side, and a Fourth Age "rebuild a realm". Those are **not** part of the first version of the new game unless
  the user asks.

---

## 6. Quests: the user's standing wishes (follow in every quest)

- **A story worth following** (the user likes how quests feel in Skyrim, The Witcher 3 and KCD2). The story matters
  more than the reward.
  - **The job is never quite what it seemed** (the remedy that does not hold; the buyer who is arming men against the
    town).
  - **People have their own reasons, and lie or hide things for them.**
  - **Endings are choices with a cost and no clean answer.**
  - **What you did comes back later:** every quest ending has an **echo**, such as a letter on the road or someone
    waiting at a place, days after. An echo that speaks of a canon event waits until story time reaches it.
- **No two quests the same shape.** "Talk to someone, go get something, talk to them again, choose who is right"
  over and over is what the user called trivial. Mix the step kinds: talk, go, slay, **search** a place for clues,
  **escort** someone, **hold** a place against waves, a **fork** part-way that changes the rest, a **skill way round a
  fight**. Give each quest **one turn the player does not see coming.**
- **Tied to the story:** in the War year a side quest should touch what is happening: the Riders in Bree-land,
  Saruman's spies and buyers (pipe-weed, Dunlendings, Lotho's men), the Rangers' watch, the messenger from Mordor at
  the Lonely Mountain, the war coming to Dale and Gondor. Never against canon. **Every town has its own story** on the
  days the great story passes through it, told from the side of ordinary folk. **Recurring faces build to a
  reckoning** across several quests.
- **Side quests matter to the war.** Each people's land has a **hope** (from "falling to shadow" to "full of hope"),
  darkened and lifted on the books' days and lifted by the side quests you do there. Hope shows in town moods, prices,
  more of the watch on the streets when it is high, night raids when it fails (never in strongholds the books keep),
  bands of the Enemy on the wild roads of a failing land, and the end fates. The main story never changes.
- **"What are you not telling me?" only where someone is really hiding something.** Succeeding makes them tell it in
  their own words, and it must change things: a new ending, a better way through, their trust or fear of you. Never a
  generic option on every offer; never just "this is a level N fight".
- **Rewards worth the trouble:** quest lines end in legendary pieces and great plans; families and guilds have lives
  of their own; consequences carry forward; an ending may need an earlier quest's outcome.
- **Fewer stops, more reasons:** only what needs the player stops them. **No interruptions in play.**
- **Quests find you:** couriers bring a letter that begins a quest (at most one courier every 3 days); a quest of a
  moment sends one at once; a quest whose giver you passed by sends one after 3 days; inns carry rumours of quests you
  have not heard of. Notice boards post **real** quests, never one-step fetch jobs.
- **A story of your own:** a life before the tale (three stages of upbringing, as in Bannerlord), and personal quests
  from that upbringing tied to the main story.
- **Deadlines** are rare; when a quest is timed, the game warns twice (a day before, then three hours before) and
  offers the road there.
- **Never stuck:** every tale must be finishable; an automatic player plays through it in the tests.
- **Every quest outcome has a test.**
- Talk tools the user chose: **showing what you found** (clues from a search open a secret with no roll); **lies that
  come back** later and cost you; **careless talk** raises the Enemy's watch, which sends watchers after you;
  **oaths** sworn at the right moments, each with a real temptation to break it, kept or broken by later deeds;
  **friends who speak for you** (a companion of the holder's people opens a secret). Every riddle goes into a
  Riddles page. Not wanted: customs, lasting trust/fear meters, riddle contests.

### Talk
- Questions you have heard out are greyed, marked "(asked)" and listed last; a choice rules out its alternatives; one
  way to say goodbye; nothing offered twice; every question gets an answer (the giver's too, when you take a job); a
  reply at the end of a thread returns to the person's other questions.
- Canon people offer quests "softly": as an added question, so their own lines stay reachable.
- **No dice rolls for skill tests in talk.** Skills have visible thresholds.
- Talking stops time (section 9).

---

## 7. The hero

- **Peoples and callings:** Men (of Bree, the Dúnedain, the Rohirrim, Gondor and more), Hobbits, Elves, Dwarves,
  Beornings, Drúedain, and an orc-born hero who starts distrusted by all. Callings such as warrior, ranger, hunter,
  warden, guardian, loremaster, minstrel, smith. A man and a woman of every people among the companions.
- **Attributes and skills** with visible thresholds, never dice; skills trained by use.
- **Standing among the free peoples** (Distrusted to Hero), never moved by fighting them: it moves through word that
  travels from their towns (quests, pickpocketing, lies, oaths), endings that help or wrong a people, the books' old
  quarrels (Elves and Dwarves, Rohan and Dunland, Bree wary of Rangers) unless a friend of the other folk is with you,
  and wearing the Enemy's make in their lands. It changes prices, who will sell fine goods, horses, Elvish healing and
  help in a fight.
- **The heart (moral standing):** mercy, cruelty, lies, oaths and carrying orc or Morgul steel move it; it shifts the
  Ring's pull, some prices and dread.
- **Breath** (stamina) for moves, **Spirit** for songs and lore, **Health**.
- Difficulty: fights must stay exciting at every level; a well-armoured veteran must still take real harm; foes harden
  with the hero and come in bands where that makes sense. Main chapters above your level are warned, never locked.

---

## 8. Controls and camera (agreed 19 Dec; for a computer)

These were built and tried in the old game (stages 1–2) and the user liked how they ran. Build them properly in the
new engine.

| Input | Does |
| --- | --- |
| Mouse | Looks around (the pointer is caught by a click on the view; Esc lets it go; opening any page lets it go) |
| W A S D | Walk in any direction at any angle, relative to the camera; slide along walls |
| Shift | Sprint (forward only) |
| Space | Jump (over low things such as fences, rocks and streams) |
| Ctrl (or C) | Toggle sneaking (crouched, quieter) — note Ctrl+W closes a browser tab, so C must work too |
| Mouse wheel | Zoom; **all the way in is first person** |
| Left click | A quick blow at the foe in front |
| Hold left, release | A power attack (costs Breath) |
| Hold right | Block with the shield or weapon, for as long as it is held |
| Alt | Dodge roll (costs Breath), sideways with A/D held, else backwards |
| E | Use what you look at: talk to a person, open a door or chest, pick up an item, use a thing. A prompt at the foot of the view says what E will do ("E  Talk to Barliman Butterbur"). **E works for people too**: the user does not want to have to walk into them. |
| 1–0, -, = | Spells, songs and abilities on hotkeys, cast at once where the crosshair points, each with its own cooldown |
| P | Pause |
| Esc | Free the mouse, then the menu |

- **Third person:** over the right shoulder, with a gentle bob with the stride. The camera pulls in rather than going
  through walls. In first person the camera is the hero's eyes and **you see the hero's own arms and hands holding
  the real weapon or bow**, swinging and drawing with the moves (user's choice, 19 Dec).
- **Bow:** when a bow is equipped, a **crosshair** appears. **Hold left to draw the bow, release to fire.** Arrows fly
  in an **arc** under gravity and take time to arrive, so far shots aim higher. Arrows are used up from the bag.
- **Full screen:** a switch in Settings (user: "make a fullscreen option").
- **Always real time** (user's choice): the world, people and foes keep moving whether or not you do. Pause, or any
  open page (talk, bag, map, menu), stops time.

---

## 9. Fighting (agreed 19 Dec)

- **Skyrim-style:** blows land where the blade goes, in free space, not on squares. The quick blow, power attack,
  block and roll above.
- **A well-timed block staggers the foe.** Blocking a great blow costs a lot of Breath.
- **Foes, "in between" Skyrim and The Witcher** (user asked what each does and accepted this):
  - ordinary blows come quickly, with a **short visible wind-up (about half a second)** that you can block;
  - **great blows have a long, obvious wind-up and a glint**, and should be dodged or stepped away from;
  - **in a group, foes take turns: no more than two press the hero at once** (the Witcher's way), so a fight can be
    read;
  - archers and casters keep their distance;
  - beasts lunge (wargs crouch and spring, spiders rear back and launch, boars paw the ground and charge);
  - trolls make slow, very heavy sweeps; bears rear up to crash down.
- **Every common foe has moves of its own by kind**, used more often the more hardened it is; some foes ride (orcs on
  wargs; Easterling and Haradrim horsemen), charge with a warning, are thrown when their beast falls, and leave horses
  to catch. A foe that gets away can come back as a nemesis.
- **Sneaking:** Ctrl/C to crouch; foes notice you later; **an eye on screen shows whether you are seen**; **sneak
  attacks hit harder**.
- **Companions fight beside you** in real time, with orders (whom to go for, how close to walk, fall back when hurt,
  archers stand off, hold here). Companions and canon people are knocked out, never killed.
- **Terrain that reacts:** fire spreads through dry grass, heath, reeds and trees from fire-arts or a struck
  tinderbox, at most a short way from where it was set and not through short green grass, leaving ash and smoke that
  blocks sight, slowed by rain; never in towns, the Old Forest, Fangorn or Elvish lands. Beasts flee fire. Deep water
  can be swum without heavy armour; you drown when breath runs out.
- **Riding:** a mount of each people (ponies of Bree, horses of the Mark, the northern Rangers' horses, Elf-horses,
  Gondor's war-horses, Dwarf ponies, the keep's own bred horses, horses caught from the Enemy's riders); faster,
  charges, can fall or bolt before wraiths.

---

## 10. The screen (HUD): option B, carved wood and gold

The user chose **option B** from four sketches. Design canvas: https://claude.ai/artifact/TKzseLzG6HWKtS3wq86FFm
(artboard "B · Carved wood and gold", and "B's compass: every marker"). Build it to match.

- **Top: a carved wooden compass band with brass edges.** It shows the time of day (sun or moon) on the left, the
  day and season on the right, and the **N / NE / E… letters** sliding as you turn. **Markers slide along it where
  things lie around you** (inspired by Skyrim, The Witcher and KCD2):
  - the **quest you follow** (gold), with its **name, task and distance** written under the compass;
  - **other quests** (silver); a **search area** ring when a place is only roughly known;
  - **towns and villages; your keep; caves and mines; ruins and barrows** (places **not found yet are faint**, as in
    Skyrim);
  - **friendly camps** (Rangers, Elves on the road, Dwarves passing), **inns, smiths, traders, notice-boards**;
  - **foes near** (red, only once they are close; brighter when they have seen you); **dangerous places** (an orc camp,
    a troll-lair, a spider wood);
  - **your own mark** set on the map; **your pony**; **companions** who have wandered off; **"something to find"**
    (a question mark, as in The Witcher: tracks, a cache, a voice in the wood); **herbs**; **hunting grounds** (as in
    KCD2).
  - A line under the compass when a **new place is found**.
- **Bottom:** **Stamina (Breath) on the left, Health in the middle, Spirit on the right**, as carved bars with gold
  edges; under them a **row of twelve hotkey slots** (1–0, -, =) in a carved wooden frame.
- Everything else (bag, journal, map, menu) is hidden while you play and opens as its own page. Nothing on screen
  that the player does not need.
- **The game's look elsewhere:** the user liked the medieval look of the first game: parchment pages, wooden plaques,
  red-leather ribbons, wax seals, an illuminated first letter, dark wood and brass. Original art only.

---

## 11. Graphics: as close to Skyrim as possible

- **The user's words:** "could we get graphics as in Skyrim or something close to it (preferably better)? Right now
  the game looks like RuneScape looked 15–20 years ago." Claude's honest answer, after
  which the user decided to start this new game: **close to Skyrim on a good PC is possible with an engine made for
  it; better than Skyrim is not realistic** for a browser game without a studio's artists. Aim as high as possible.
- **Realistic, grown-up, never cartoony.** The user rejected: chibi or "pokemon-ish" people; Quaternius's Ultimate
  Monsters as too cartoonish and kid-friendly; code-built "blob" creatures (the user called the old code-built dragon
  "the ugliest dragon I've ever seen"); low-poly flat-coloured scenery.
- **What gets close to Skyrim** (plan):
  - **Real terrain**: a height-mapped landscape with real hills, valleys, cliffs and mountains; **realistic textures**
    blended by slope and height (grass, earth, rock, mud, snow), from Poly Haven (CC0) or similar;
  - **Dense grass and plants** that move in the wind; **realistic trees** (made in code or from CC0 models) with the
    right kinds for each land (the Old Forest's old trees, Chetwood, birches, pines, the Shire's hedges);
  - **Sky and light**: HDRI or physical sky, sun and moon, real shadows, ambient occlusion, haze on distant hills,
    a long view distance, fog and mist, bloom, a filmic colour curve;
  - **People**: realistic bodies and faces (MakeHuman exports are CC0; Quaternius's Universal Base Characters and
    Modular Character Outfits, which the user supplied, were used in the old game for farmers, townsfolk and
    Rangers), every person looking different in face and clothes, **dressed by their people** (hobbit yellows and
    greens, Elven greys, Dwarf hoods, Rohan green, Gondor sable…), animated with Quaternius's **Universal Animation
    Library 1 and 2** (the user supplied them; CC0);
  - **Buildings** shaped by their people, with real materials (stone and slate, timber and thatch, plaster);
  - **Creatures** as the books describe them: wargs bigger than wolves, man-sized spiders and a huge Shelob, trolls
    half again a man's height with stone-grey hide, the Balrog of shadow and flame, Ents with bark and moss, great
    eagles, and an **artist-made dragon** (Claude found Regina Cachoa's free "European Dragon" on Sketchfab, CC-BY,
    animated; the user was to download it).
- **Performance:** a good PC first; measure frame time and draw calls; stream the world in chunks; use levels of
  detail and instancing; nothing should stall when walking around. The user notices lag and jumps and dislikes them.
- **The living layer** the user asked for (keep it cheap): chimney smoke, lit windows at night, flickering fires,
  water, wind in grass, birds (gulls, swans, crows and crebain), fireflies, fish; snow on roofs in winter, autumn gold,
  Shire blossom in April; signs of the war on their dates and the healing after.
- **Landmarks seen from afar** (only Bag End has the green round door).
- **Assets the user already gathered** (in the old repo, `tools/models3d.py` and `public/models3d/`; credits in
  `ATTRIBUTION.md`): Quaternius Universal Animation Library 1 and 2, Universal Base Characters, Modular Character
  Outfits – Fantasy, Medieval Village MegaKit, Fantasy Props MegaKit, Stylized Nature MegaKit, Textured Stylized Trees,
  Ultimate Nature, Modular Dungeon; KayKit and Kenney kits. Most of these are stylized: use them only where they fit
  a realistic look, and look for more realistic CC0 sources first.

---

## 12. Sound

- **Music by mood and place** (halls, the sea, the deeps, sorrow by graves, night in the open, a great foe) and
  **voices** are wanted; voices softer when words are said low, slower in grief. No music from the films or other
  games.
- **Sound effects were "not wanted" in the old game.** A real-time Skyrim-style game may need them (blows, footsteps,
  arrows). **Ask the user before adding any sound effects.**

---

## 13. Ideas from the first game the user wants (carry over the ideas, not the mechanics; ask about the order)

These were requested and built in the first game. **Carry over the ideas, not necessarily the mechanics** (user, 19
Dec). The old versions were made for a square-based, turn-based game seen from above, and their rules, numbers and
menus may not fit a real-time open world played behind the hero. For each one, keep what the user wanted from it (the
experience and the feeling) and design the mechanics fresh for the new game. Propose the new design to the user and
get their yes before building it (section 0). The old designs in the repo and project docs are background for what
the user liked, not specifications to copy. Also **ask the user which come first** (section 15).

- **Crafting**: herb virtues learned by Healing, tasting and brewing; herb quality; runes of three letters (cirth,
  tengwar, letters of Westernesse) cut by their peoples' smiths, slots by rarity; metals (Dwarf-steel, Elven steel,
  Westernesse steel, orc-iron, mithril); weapons earn names by deeds; cursed things.
- **The workshop**: commissions forged at once by a master of the forge's people (Dwarf-made, Elven-wrought,
  Gondor-forged, Rohirric, Dale-made), gated by standing; matched gear sets.
- **Unknown things**: legendary pieces and draughts found unnamed and learned by Lore, use, buying or a loremaster;
  Gondolin blades shine blue near orcs.
- **Hunting and the hearth**: deer, hares, boar, wild goats, fowl by region (no game in towns, Elvish woods, Fangorn,
  the Old Forest, the Barrow-downs, Beorn's lands, the Enemy's lands); game notices you by your Stealth and runs; meat
  and hides; **cooking at a hearth** into meals that heal and help. (Camp-making is not wanted.)
- **Companions**: a man and a woman of every people, plus Rúk (a female orc tracker of Gundabad who deserted and was
  taken in by Beornings); each won by a personal War-year quest; each brings a small boon. One invented specialist
  per guild. Followers with orders and gear.
- **Romance, family and lineage**: romance only with invented companions, for heroes of either sex with companions of
  either sex, never any prejudice; betrothal, a wedding at the keep, children, war orphans; a family tree per profile
  across journeys. Partners and children never come to harm.
- **Amon Tirn, the keep and the town builder** (the user loved this): an invented Dúnadan watch-tower that starts in
  ruins; you restore it section by section, build a vale (woodcutters, quarries, fields, pastures, a mine) and a town,
  Tirnford, with free placement, construction sites, burgage plots, house levels, production chains, storage and
  spoiling, winter, sickness, fire, raids and folk who leave, after **Manor Lords, Foundation and Farthest
  Frontier**. Its secrets: the Roots of Amon Tirn (a deep dungeon of puzzles), the walled garden and the Tirn-oak. In
  the new open world it should be a real place on the land.
- **Guilds** (eight, each with rank quests and a hall), **households and trades** with lives of their own.
- **The Book of the Road**: a page per way of the game, opened as you meet it, plus one-time tips.
- **Chronicles of lives**; **achievements** per profile.
- **Obstacles**: optional sealed places that need a tool, strength, knowledge or time; you see what is behind before
  you can open it, and the journal lists them.

---

## 14. Not wanted (the user's decisions)

- Anything childish, cartoonish, chibi, "pokemon-ish" or RuneScape-like in the art.
- Film imagery; quoting Tolkien; changing canon; the hero taking a canon hero's place.
- Religious symbols or buildings.
- **One-step fetch quests** (retired for being trivial); the same quest shape over and over.
- The story moving by itself.
- Dice rolls for skill tests in talk.
- Toymakers and lamp-makers; shops as bare open stalls.
- **Footprints or tracks** on the ground (confusing, and they slowed the game).
- Stances; an arrow pad on screen.
- Graves of fallen heroes from other journeys; camp-making; a daily challenge; seasonal feasts at the keep.
- Film or other games' music. Sound effects (until the user says otherwise).
- Interruptions in play; anything that stops the game to ask when it need not.
- Monsters from outside Tolkien anywhere except optional deep dungeons.

---

## 15. Open questions: ask the user before building these

Ask these with AskUserQuestion (recommended option first) when you reach them. Do not guess.

1. **The new repo and the game's name** (e.g. a new private repo and its own Cloudflare Worker). Should the old game
   stay live for phones?
2. **Phones:** a lighter version with on-screen controls (stick, swipe to look, buttons), or PC only, with phones
   keeping the old game?
3. **The first region's size and walking times** (recommendation: about Skyrim's size for the Shire to Rivendell;
   walking the Road from Hobbiton to Rivendell in roughly 45–60 minutes of real time).
4. **Interiors:** houses, inns and halls open inside the one world without loading (the ideal), or enter by a door
   into a separate inside (Skyrim's way, easier and faster)? Caves and dungeons the same question.
5. **The length of a day** in real time (old game: about 15–20 minutes; Skyrim: about 72).
6. **Which carried-over ideas come in which order, and the new design of each** (section 13).
7. **Sound effects:** yes or no.
8. **Whether to reuse the old game's content**: its quests, dialogue, characters, items and lore are data in the old
   repo (`src/content/`), written for a square-based, turn-based game. Recommendation: carry over the stories, people
   and lore and the canon checks, and rework anything that depends on squares, turns or the old systems' mechanics.
9. **The dragon and other artist-made models**: has the user downloaded the European Dragon (CC-BY, credit Regina
   Cachoa)? Any other models they want to supply?

---

## 16. Suggested build order (each stage sent to the user to try)

1. **A test landscape** to prove the graphics before anything else: a few square kilometres of Bree-land with real
   terrain, textures, grass, trees, sky, light, haze and one town (Bree) seen from outside. The user judges the look.
2. **Moving and the camera**: free movement, mouse look, sprint, jump, sneak, zoom to first person, full screen;
   collisions; streaming the world.
3. **Fighting**: blows, power attacks, blocks, rolls, foes' tells and turn-taking, the glint, foes' own moves.
4. **Bow, spells and first-person arms**: crosshair, drawing, arcing arrows, hotkeys with cooldowns.
5. **E to use, talk and the HUD**: the compass band and its markers, the bars, the hotkey row.
6. **The story's first chapter** in Bree-land, with quests that follow section 6.
7. Then the carried-over ideas (section 13), each designed fresh for the new game, in the order the user chooses.

---

## 17. Where to find more

- **The old game's repo, `vighardt/Wayfarer`:** `CLAUDE.md` (working rules and quest rules), `docs/DECISIONS.md`,
  `docs/STATUS.md`, `src/content/` (quests, dialogue, creatures, items, canon names, canon weather, tongues, sides,
  hope, echoes), `src/ui3d/` (the old 3D view: free movement in `free.ts`, real-time fighting in `fight.ts`, people
  in `humans.ts` and `ubc.ts`), `ATTRIBUTION.md` (credits for every asset).
- **The claude.ai project "LOTR Game"** (docs written by Claude): `claude/hero_controls.md` (controls, fighting and
  HUD as agreed), `claude/three_d.md` (the 3D work), `claude/quest_design.md`, `claude/decisions.md`,
  `claude/open_world_plan.md`, `claude/castle_city.md`, `claude/builder_journey.md`, `claude/keep_and_hunting.md`,
  `claude/keep_journey_more.md`, `claude/keep_journey_war_and_research.md`, `claude/freed_prisoners.md`,
  `claude/roadmap.md`.
- **The HUD design canvas:** https://claude.ai/artifact/TKzseLzG6HWKtS3wq86FFm
