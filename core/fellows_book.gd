## What those who walk with the hero (core/fellows.gd) have to say, their own quests, and where in the land
## these play out. The same small language as core/quest_book.gd, which takes all of this in with its own.
## Pure data and rules, no nodes; world/fellows_tale.gd sets it up in the world.
class_name FellowsBook
extends RefCounted

const CLOAK := "grey_cloak"
const THINGS := "missing_things"
const HAMMER := "brothers_hammer"
const WATCH := "the_long_watch"
const VERSES := "old_verses"

const QUESTS := {
	"grey_cloak": {
		"title": "The Grey Cloak",
		"stages": {
			"ridge": "Nat cannot forget the man in the grey cloak who watched us from the ridge above the Archet farm. He wants to look at the place. The ridge is a little way north of the farm.",
			"tower": "Under a stone on the ridge there was a scrap of leather with a tower scratched on it. Nat knows an old watch-tower north of the Road, short of the Weather Hills, that hunters keep away from.",
			"talk": "In the ruined watch-tower there was a dry corner, a stack of cut wood, and a mark cut in the wall: a circle with a notch in it. Nat has not said a word since. I should talk to him.",
		},
		"outcomes": {
			"mark": "In the old watch-tower Nat cut his own mark under the Ranger's, a rushlight, and left them his second-best bowstring. If they want him, they will know where to look.",
			"own": "In the old watch-tower I told Nat that Bree-land needs a hunter of its own as much as it needs Rangers. He thought about it, stacked more wood in the dry corner for whoever comes next, and came away.",
			"told": "I told Nat whose cloak it was that he saw on the ridge above Archet. He went rather red, and has been practising with the bow before breakfast ever since.",
		},
		"echoes": {
			"mark": {"after_days": 6, "text": "A shepherd on the Road has a message he does not understand: there is a second notch in the circle, and it is for the lad from Archet. Nat makes him say it three times."},
			"own": {"after_days": 6, "text": "They say in Archet that somebody has been leaving a brace of coneys at the poorest doors. Nat says he has no idea who that could be."},
			"told": {"after_days": 5, "text": "Nat finds a grey-fletched arrow stuck in the turf beside his bedroll in the morning. He looks at it for a long time, and puts it in his quiver, and does not shoot it."},
		},
	},
	"missing_things": {
		"title": "Things Gone Missing",
		"stages": {
			"ask": "Things go missing from the doorsteps of Staddle: a ham, a copper pan, a pair of boots. The village looks at Sorrel Brockhouse, who is out at night after herbs and answers to nobody. She says it is not her, and asked me to look about Staddle for myself.",
			"farm": "In a hedge at Staddle there was a horn spoon in a twist of sacking that smelt of peat smoke. Nobody in Staddle burns peat. There is an old empty farm north-west of Bree, where the ground is wet and black.",
			"heap": "The Men at the empty farm have been buying what is stolen, for next to nothing. They are out of the way now. I should see what lies in the farm.",
			"choose": "The takings were all there, tied up in a tablecloth with P. B. sewn in the corner: Perrin Brockhouse, Sorrel's own cousin. I should tell Sorrel, and nobody else.",
		},
		"outcomes": {
			"truth": "Staddle got its ham and its pans and its boots back, and the truth with them. Perrin Brockhouse is mending fences for every house he robbed, and Staddle says good morning to Sorrel again, rather loudly.",
			"kept": "Staddle got its things back, set out in a row by the well one morning, and never learnt who took them. Sorrel spoke to her cousin alone. Staddle still looks at her sideways, and she says she can bear it.",
		},
		"echoes": {
			"truth": {"after_days": 4, "text": "In Staddle the fences have never been in such good order. Perrin Brockhouse has blisters, and has been given a slice of the ham."},
			"kept": {"after_days": 4, "text": "Perrin Brockhouse has gone as a farm lad to Combe, up before the birds and asleep before supper. He sends Sorrel his wages to keep for him, and never says why."},
		},
	},
	"brothers_hammer": {
		"title": "My Brother's Hammer",
		"stages": {
			"yard": "Hannar, a Dwarf, sits by the Forsaken Inn with a bad knee and a worse temper. His brother Hannin came this way at midsummer and has not been heard of. He asked me to look round the ruined inn, since he cannot bend to it himself.",
			"tower": "On the inn's door-post there was a maker's mark, a hammer in a ring, freshly cut, and beside it a ragged red kerchief on a nail. Hannar knows the mark. The kerchief is from the band that lies up in the broken tower, in the Lone-lands south of the Weather Hills' end.",
			"talk": "I have Hannin's hammer out of the broken tower. There are marks cut along the haft. I should show it to Hannar.",
		},
		"outcomes": {
			"sent": "Hannin was not robbed: he sold his hammer himself, to pay a debt he was ashamed of, and cut the price on the haft. I told Hannar to send it after him to the Blue Mountains with not a word of blame, and he did.",
			"kept": "Hannin was not robbed: he sold his hammer himself, to pay a debt he was ashamed of, and cut the price on the haft. Hannar will carry it until his brother asks him for it to his face.",
		},
		"echoes": {
			"sent": {"after_days": 9, "text": "Dwarves on the Road have a packet for Hannar: a ring of iron, badly made, by somebody whose hands shook. Hannar puts it on at once and is rude to everyone until evening."},
			"kept": {"after_days": 9, "text": "Dwarves on the Road say Hannin is well, and working, and turned white when he heard who has his hammer. \"Good,\" says Hannar, and then, much later: \"Well, is he?\""},
		},
	},
	"the_long_watch": {
		"title": "The Long Watch",
		"stages": {
			"dusk": "At the fallen steading north-east of the marshes a woman of the Rangers, Saerwen, has kept a watch alone for nine nights. Something comes at night that she cannot meet alone. I said I would stand it with her. I should come back after dark.",
			"hold": "Wolves are coming in over the broken walls. Saerwen and I must hold the steading.",
			"talk": "The wolves broke before morning, and the great one lies by the wall. I should talk to Saerwen.",
		},
		"outcomes": {
			"held": "I held the fallen steading through the night with Saerwen of the Rangers. She slept two hours by the wall while I sat up, and said it was the best thing anyone had given her that year.",
		},
		"echoes": {
			"held": {"after_days": 5, "text": "A drover on the Road says he came by the fallen steading at night, with forty sheep, and nothing followed him. He wonders who he ought to thank."},
		},
	},
	"old_verses": {
		"title": "Verses on Old Stones",
		"stages": {
			"seek": "Thavrel of Rivendell is looking for a song that was cut in stone when the North-kingdom was young, a verse in each of three towers. The rain has had an age to read them, and she would like to be quicker than the rain. The old watch-tower, the broken tower, and the ruined keep in the Trollshaws.",
			"choose": "All three verses are found, and the last line of the last one is gone. I should talk to Thavrel about what is to be done with the song.",
		},
		"outcomes": {
			"written": "Thavrel has written the watchmen's song down for the house in the valley, with a gap where the last line was. She says a gap is also something that a mason made.",
			"mended": "I gave Thavrel a last line for the watchmen's song, out of what I know of the North. She wrote it in smaller letters, so that nobody would be deceived, and sings it all the same.",
			"left": "We left the watchmen's song to the towers and the rain. Thavrel knows it by heart, and says that is a stone too, of a kind, and wears more slowly.",
		},
		"echoes": {
			"written": {"after_days": 8, "text": "An Elf on the Road is humming something as he passes. He stops where a line is missing, and smiles, and goes on from the next."},
			"mended": {"after_days": 8, "text": "An Elf on the Road is humming the watchmen's song, all of it, to the end. He bows to you before you have said a word."},
			"left": {"after_days": 8, "text": "Shepherds under the Weather Hills say that on a still evening somebody sings in the old tower, a woman, and that the sheep like it."},
		},
	},
}

## What the compass and the journal's short line say: quest -> stage -> [task, spot].
const TASKS := {
	"grey_cloak": {"ridge": ["Look at the ridge north of the Archet farm", "ridge"], "tower": ["Look round the old watch-tower", "north_tower"], "talk": ["Talk to Nat", ""]},
	"missing_things": {"ask": ["Look about Staddle", "staddle_hedge"], "farm": ["Go to the empty farm north-west of Bree", "bree_steading"], "heap": ["See what lies in the empty farm", "bree_steading"], "choose": ["Tell Sorrel what you found", "staddle"]},
	"brothers_hammer": {"yard": ["Look round the ruins of the Forsaken Inn", "inn_post"], "tower": ["Get the hammer out of the broken tower", "lone_tower"], "talk": ["Show Hannar the hammer", "forsaken_inn"]},
	"the_long_watch": {"dusk": ["Come to the fallen steading after dark", "lone_steading"], "hold": ["Hold the steading", "lone_steading"], "talk": ["Talk to Saerwen", "lone_steading"]},
	"old_verses": {"seek": ["Find the verses in the three old towers", "verse"], "choose": ["Talk to Thavrel about the song", ""]},
}

## Things to look at while a quest stands at a stage: [key, what it is called, quest, stage, spot, beside it].
const CLUES := [
	["cloak_ridge", "a stone set on edge", CLOAK, "ridge", "ridge", Vector2.ZERO],
	["cloak_tower", "a mark cut in the wall", CLOAK, "tower", "north_tower", Vector2(2.4, 1.6)],
	["things_hedge", "something in the hedge", THINGS, "ask", "staddle_hedge", Vector2.ZERO],
	["things_heap", "a bundle in a tablecloth", THINGS, "heap", "bree_steading", Vector2(2.0, 1.0)],
	["hammer_post", "marks on the door-post", HAMMER, "yard", "inn_post", Vector2.ZERO],
	["verse_1", "letters under the moss", VERSES, "seek", "north_tower", Vector2(-2.4, 1.8)],
	["verse_2", "letters under the moss", VERSES, "seek", "lone_tower", Vector2(-2.2, 2.0)],
	["verse_3", "letters under the moss", VERSES, "seek", "trollshaw_keep", Vector2(3.0, 2.4)],
]
## Bands of Men who are there while a quest stands at a stage: group -> [quest, stage, spot, how many, who speaks for them, beside the spot].
const BANDS := {
	"farm_buyers": [THINGS, "farm", "bree_steading", 2, "farm_buyer", Vector2(4.0, 13.0)],
	"tower_men": [HAMMER, "tower", "lone_tower", 3, "tower_man", Vector2(3.0, 12.0)],
}
const VERSE_SPOTS := {"verse_1": "north_tower", "verse_2": "lone_tower", "verse_3": "trollshaw_keep"}

const TRIGGERS := [
	{"on": "pickup", "key": "cloak_ridge", "cond": {"quest": CLOAK, "stage": "ridge"}, "effects": [{"msg": "From here one sees the farm, the fields and a long piece of the Road, and is seen by nobody. Somebody knew that."}, {"quest": CLOAK, "stage": "tower"}]},
	{"on": "pickup", "key": "cloak_tower", "cond": {"quest": CLOAK, "stage": "tower"}, "effects": [{"quest": CLOAK, "stage": "talk"}]},
	{"on": "pickup", "key": "things_hedge", "cond": {"quest": THINGS, "stage": "ask"}, "effects": [{"quest": THINGS, "stage": "farm"}]},
	{"on": "struck", "key": "farm_buyers", "cond": {"quest": THINGS, "stage": "farm"}, "effects": [{"setFlag": "farm_buyers_hostile"}]},
	{"on": "cleared", "key": "farm_buyers", "cond": {"quest": THINGS, "stage": "farm"}, "effects": [{"quest": THINGS, "stage": "heap"}]},
	{"on": "pickup", "key": "things_heap", "cond": {"quest": THINGS, "stage": "heap"}, "effects": [{"quest": THINGS, "stage": "choose"}]},
	{"on": "pickup", "key": "hammer_post", "cond": {"quest": HAMMER, "stage": "yard"}, "effects": [{"quest": HAMMER, "stage": "tower"}]},
	{"on": "struck", "key": "tower_men", "cond": {"quest": HAMMER, "stage": "tower"}, "effects": [{"setFlag": "tower_men_hostile"}]},
	{"on": "cleared", "key": "tower_men", "cond": {"quest": HAMMER, "stage": "tower"}, "effects": [{"give": "brother_hammer"}, {"quest": HAMMER, "stage": "talk"}]},
	{"on": "enter", "key": "steading_night", "cond": {"quest": WATCH, "stage": "dusk"}, "effects": [{"msg": "\"There,\" says Saerwen, very quietly. \"By the thorn. Do you see its eyes?\""}, {"quest": WATCH, "stage": "hold"}]},
	{"on": "cleared", "key": "steading_wolves", "cond": {"quest": WATCH, "stage": "hold"}, "effects": [{"quest": WATCH, "stage": "talk"}]},
	{"on": "pickup", "key": "verse_1", "cond": {"quest": VERSES, "stage": "seek"}, "effects": [{"setFlag": "verse_1"}, {"msg": "The letters come up under your thumb: \"We were set here to watch, and we watch. The wind is our only relief.\""}, {"learn": "lore", "points": 10}]},
	{"on": "pickup", "key": "verse_2", "cond": {"quest": VERSES, "stage": "seek"}, "effects": [{"setFlag": "verse_2"}, {"msg": "The letters come up under your thumb: \"They sent us bread, then word of bread, then word. Still there is a light on the hill.\""}, {"learn": "lore", "points": 10}]},
	{"on": "pickup", "key": "verse_3", "cond": {"quest": VERSES, "stage": "seek"}, "effects": [{"setFlag": "verse_3"}, {"msg": "The letters come up under your thumb: \"If you read this, and no one stands here, then...\" The rest has gone to the rain."}, {"learn": "lore", "points": 10}]},
	{"on": "pickup", "key": "verse_1", "cond": {"all": [{"flag": "verse_2"}, {"flag": "verse_3"}, {"quest": VERSES, "stage": "seek"}]}, "effects": [{"quest": VERSES, "stage": "choose"}]},
	{"on": "pickup", "key": "verse_2", "cond": {"all": [{"flag": "verse_1"}, {"flag": "verse_3"}, {"quest": VERSES, "stage": "seek"}]}, "effects": [{"quest": VERSES, "stage": "choose"}]},
	{"on": "pickup", "key": "verse_3", "cond": {"all": [{"flag": "verse_1"}, {"flag": "verse_2"}, {"quest": VERSES, "stage": "seek"}]}, "effects": [{"quest": VERSES, "stage": "choose"}]},
]

## What one of them says, in passing, when a place is first seen together: place id -> who -> words.
const REMARKS := {
	"weathertop": {"nat": "You could see the whole world from up there. And the whole world could see you.", "sorrel": "It is only a hill. I shall keep telling myself that.", "hannar": "Good stone, once. Whoever threw it down worked hard at it.", "saerwen": "Do not stand against the sky up there. Walk below the edge.", "thavrel": "There was a tower on it, and a light in the tower. I have it from one who saw it."},
	"barrow_downs": {"nat": "We go round, don't we? Tell me we go round.", "sorrel": "My gran had a rule about this place. The rule was no.", "hannar": "Treasure. And I would not touch one coin of it.", "saerwen": "By day, and on the hilltops, and gone before the mist.", "thavrel": "They were laid here with honour. What came after was not theirs."},
	"midgewater": {"nat": "What do they eat when they can't get hunter?", "sorrel": "There is good bogbean here. There is good everything here, if you can stand it.", "hannar": "I have been bitten through a beard.", "saerwen": "Nobody will follow us through it. That is its one virtue.", "thavrel": "Even here there are frogs who believe it the fairest place in the world."},
	"last_bridge": {"nat": "I've never been this far. Will won't believe the half of it.", "sorrel": "Three arches. I counted twice, in case.", "hannar": "No dwarf built that. It has stood all the same.", "saerwen": "Look before you cross. Always look.", "thavrel": "Now the wind smells of home."},
	"trollshaws": {"nat": "Why is it called that? No, don't.", "sorrel": "Mushrooms everywhere, and nobody picking them. That tells you something.", "hannar": "By day they are stone. By night I am on a hill.", "saerwen": "Be off this ground by dusk, or be ready.", "thavrel": "These woods remember being gardens."},
	"brandywine_bridge": {"nat": "Do they let Big Folk over?", "sorrel": "I've cousins over there. They think we live in trees.", "hannar": "A sound bridge, and a toll of gossip at both ends.", "saerwen": "We have watched this river a long time. They do not know it. That is as it should be.", "thavrel": "I like a people who plant hedges."},
	"bree": {"sorrel": "Too many boots, too few brooms.", "hannar": "The beer is better than the masonry.", "saerwen": "They will look at my cloak and count their spoons. It is no matter.", "thavrel": "So many doors, and somebody behind each. How do they sleep?"},
	"grey_havens": {"nat": "Is that... is that the sea?", "sorrel": "It smells of soup and goodbyes.", "hannar": "I will look at the ships. I will not look at the water.", "saerwen": "I had not thought to stand here. Give me a moment.", "thavrel": "Not yet. I can hear it, and I say: not yet."},
}

static func remark(place: String, id: String) -> String:
	return String(REMARKS.get(place, {}).get(id, ""))

# ------------------------------------------------------------------ where

static var _spots := {}
## A spot of the quests, or where one of them lives.
static func spot(name: String, hm: HeightMap) -> Vector2:
	if _spots.has(name):
		return _spots[name]
	var p := Vector2.INF
	match name:
		"archet_farm":
			var f := VillagePlan.farm(hm)
			if not f.is_empty():
				p = f.pos + Vector2(sin(f.facing), cos(f.facing)) * (float(f.size.y) * 0.5 + 5.0) + Vector2(cos(f.facing), -sin(f.facing)) * 2.0
		"ridge":
			var f := VillagePlan.farm(hm)
			if not f.is_empty():      # the highest ground within sight north of the farm
				var best := -INF
				for i in range(-4, 5):
					for k in 7:
						var q: Vector2 = f.pos + Vector2(i * 22.0, -110.0 - k * 18.0)
						var h := hm.height(q.x, q.y)
						if h > best and VillagePlan.way_distance(q, 12.0) > 6.0 and Waters.depth(q, h) <= 0.0:
							best = h
							p = q
		"staddle", "staddle_hedge":
			var c: Vector2 = VillagePlan.VILLAGES.staddle.centre
			var from := 14.0 if name == "staddle" else 34.0
			for k in 160:      # outward in a spiral, to the first clear ground off the ways
				var q := c + Vector2.from_angle(k * 2.4) * (from + k * 0.35)
				if VillagePlan._free("staddle", q, 2.5, 2.0):
					p = q
					break
		"forsaken_inn":
			p = WorldLayout.FORSAKEN_INN + Vector2(-7.5, 9.5)
		"inn_post":
			p = WorldLayout.FORSAKEN_INN + Vector2(3.0, 7.5)
		"rivendell":
			var at := Rivendell.frame() * Vector3(-7.5, 0.0, 15.5)
			p = Vector2(at.x, at.z)
		_:
			for w: Array in WildPlaces.NAMED:
				if w[0] == name:
					p = w[4]
	_spots[name] = p
	return p

## The verse still to be found that lies nearest to p.
static func next_verse(flags: Dictionary, p: Vector2, hm: HeightMap) -> Vector2:
	var best := Vector2.INF
	for v: String in VERSE_SPOTS:
		var at := spot(VERSE_SPOTS[v], hm)
		if not flags.has(v) and (best == Vector2.INF or p.distance_to(at) < p.distance_to(best)):
			best = at
	return best

# ------------------------------------------------------------------ what they say

## Whom one talks to: Nat had a talk of his own before he took the road (core/quest_book.gd).
static func talk_of(id: String) -> String:
	return "nat_road" if id == "nat" else id

const FAREWELL := {"text": "Farewell."}

## The talk every one of them has besides: what to do now, what to wear, and going home.
static func _walking(id: String, on_road: String, at_home: String, wait: String, back: String, nodes: Dictionary, own: Array) -> Dictionary:
	var name: String = Fellows.ALL[id].short
	var out := nodes.duplicate()
	out["road"] = {"text": on_road, "options": own + [
		{"text": "Wait for me here.", "cond": {"not": {"fellow": id, "is": "waiting"}}, "effects": [{"fellow": id, "do": "wait"}, {"msg": wait}]},
		{"text": "Come along, then.", "cond": {"fellow": id, "is": "waiting"}, "effects": [{"fellow": id, "do": "come"}]},
		{"text": "Keep further back.", "cond": {"not": {"fellow": id, "is": "far"}}, "effects": [{"fellow": id, "do": "far"}]},
		{"text": "Stay close to me.", "cond": {"fellow": id, "is": "far"}, "effects": [{"fellow": id, "do": "near"}]},
		{"text": "I have something for you to wear.", "effects": [{"fellow": id, "do": "gear"}]},
		{"text": "Go home for now. I will come for you.", "effects": [{"fellow": id, "do": "leave"}, {"msg": back}]},
		{"text": "Let us go on."}]}
	out["home"] = {"text": at_home, "options": own + [
		{"text": "Walk with me, %s." % name, "cond": {"room": true}, "effects": [{"fellow": id, "do": "join"}, {"msg": "%s walks with you." % name}]},
		{"text": "I have two at my side already. Another day.", "cond": {"room": false}},
		{"text": "I have something for you to wear.", "effects": [{"fellow": id, "do": "gear"}]},
		FAREWELL]}
	return out

static func _join(id: String) -> Array:
	var name: String = Fellows.ALL[id].short
	return [{"text": "Then walk with me.", "cond": {"room": true}, "effects": [{"fellow": id, "do": "join"}, {"msg": "%s walks with you. (G sends your friends at a foe, or bids them wait and come.)" % name}]},
		{"text": "Come with me, when I have room for one more.", "cond": {"room": false}, "effects": [{"fellow": id, "do": "join"}, {"msg": "%s will be here when you have need." % name}]}]

static func talks() -> Dictionary:
	return {
	"nat_road": {"id": "nat_road", "speaker": "Nat Rushlight",
		"entries": [{"cond": {"quest": CLOAK, "stage": "talk"}, "node": "mark"}, {"cond": {"fellow": "nat", "is": "with"}, "node": "road"}, {"node": "home"}],
		"nodes": _walking("nat",
			"\"Where to?\" says Nat. He has his bow strung already. He has had it strung since breakfast.",
			"Nat jumps up from the well-side. \"Is it today? Will has had me splitting logs since you left. I've split all of them.\"",
			"\"Right here,\" says Nat. \"On this very spot. I won't move.\"",
			"\"I'll tell Will you sent me,\" says Nat, \"or he'll say I ran away.\" He is off up the lane.",
			{
				"cloak": {"text": "\"It was the way he stood,\" says Nat. \"Everybody I know leans on something. He just stood there, like a post that's been there longer than the fence. I want to see what he saw. There's a ridge north of the farm. Will you come and look?\"",
					"options": [{"text": "Let us look at the ridge.", "effects": [{"quest": CLOAK, "stage": "ridge"}]}, {"text": "Not now."}]},
				"will": {"text": "\"Will was eleven when Father went through the ice, and I was four. He never said, but he counts me. When I come in at night he looks up, and I can see him count: one. Then he goes back to his boots.\" He pulls at the bowstring. \"I ought to come home more.\"",
					"options": [{"text": "You ought.", "next": "will_yes"}, {"text": "He let you go, though.", "next": "will_go"}]},
				"will_yes": {"text": "\"I know,\" says Nat, and is quiet for quite half a minute.", "options": [{"text": "Let us go on."}]},
				"will_go": {"text": "\"He did.\" Nat grins. \"He gave me the good cloak. He must have thought somebody ought to look respectable.\"", "options": [{"text": "Let us go on."}]},
				"mark": {"text": "Nat runs his thumb round the circle in the stone. \"They've been here all the time. They sit in the rain and look at our chimneys, and we tell each other the Rangers are rogues.\" He looks up. \"I could cut my mark under it. They'd know somebody had seen them. Or is that a stupid thing to do?\"",
					"options": [{"text": "Cut your mark. Let them come to you.", "effects": [{"quest": CLOAK, "complete": "mark"}, {"fellow": "nat", "do": "bond"}]},
						{"text": "Bree-land needs a hunter of its own, too.", "effects": [{"quest": CLOAK, "complete": "own"}, {"fellow": "nat", "do": "bond"}]},
						{"text": "I know whose cloak that was. Her name is Saerwen.", "cond": {"fellow": "saerwen", "is": "known"}, "effects": [{"quest": CLOAK, "complete": "told"}, {"fellow": "nat", "do": "bond"}, {"msg": "\"Her?\" says Nat."}]}]},
			},
			[{"text": "You were thinking about the grey cloak.", "cond": {"quest": CLOAK, "notStarted": true}, "next": "cloak"}, {"text": "Tell me about Will.", "next": "will"}])},

	"sorrel": {"id": "sorrel", "speaker": "Sorrel Brockhouse",
		"entries": [{"cond": {"fellow": "sorrel", "is": "with"}, "node": "road"}, {"cond": {"all": [{"quest": THINGS, "done": true}, {"flag": "sorrel_asked", "not": true}]}, "node": "asked"}, {"cond": {"fellow": "sorrel", "is": "home"}, "node": "home"},
			 {"cond": {"quest": THINGS, "stage": "choose"}, "node": "cousin"},
			{"cond": {"quest": THINGS, "stage": ["ask", "farm", "heap"]}, "node": "busy"}, {"node": "first"}],
		"nodes": _walking("sorrel",
			"Sorrel has stopped to look at something small beside the path. \"I am listening,\" she says, not looking up.",
			"Sorrel is tying bundles of something bitter-smelling to a string. \"Well met,\" she says. \"I was hoping it would be you, and not Mistress Tunnelly about her cough.\"",
			"Sorrel sits down against a stone and is, at once, rather hard to see.",
			"\"There's comfrey wants lifting anyhow,\" says Sorrel. She is out of sight in ten steps, and you were watching.",
			{
				"first": {"text": "A small, brown, bright-eyed woman of the hobbits stands with a basket on her arm, and looks at you as if you might be useful. \"You are not from Staddle. Good. In Staddle they have stopped saying good morning to me. A ham goes, and a copper pan, and old Banks's boots, and who is out at night? Sorrel is, after moonwort. So.\"",
					"options": [{"text": "And did you take them?", "next": "did"}, {"text": "Who do you think it was?", "next": "who"}, FAREWELL]},
				"did": {"text": "\"What would I do with Banks's boots?\" She lifts one bare brown foot and looks at it, and then at you. \"I could shout. Then they would say I shouted. Somebody with no cousins here ought to look about, and I would rather it were somebody who asks straight out.\"",
					"options": [{"text": "I will look about.", "effects": [{"quest": THINGS, "stage": "ask"}]}, {"text": "It is no business of mine."}]},
				"who": {"text": "\"I think it is somebody who knows which doorsteps have hams on them,\" she says slowly, \"and I do not like that thought, so I have not finished it.\"",
					"options": [{"text": "I will look about.", "effects": [{"quest": THINGS, "stage": "ask"}]}, {"text": "It is no business of mine."}]},
				"busy": {"text": "\"Anything?\" says Sorrel. She sees by your face that there is not, yet. \"Two more doors were shut today. They shut them gently. That is the worst of it.\"", "options": [FAREWELL]},
				"cousin": {"text": "She looks at the two letters on the tablecloth for some time. \"Perrin,\" she says. \"He is nineteen. He owes money to some lout in Bree, and he smiled at me on Highday and asked if they were being unkind.\" She folds the cloth very small. \"Well. What would you do?\"",
					"options": [{"text": "Tell Staddle the truth. You have carried this long enough.", "effects": [{"quest": THINGS, "complete": "truth"}, {"fellow": "sorrel", "do": "bond"}, {"msg": "\"Yes,\" says Sorrel, and puts her basket down, and goes to knock at the first door."}]},
						{"text": "Set the things by the well, and speak to him alone.", "effects": [{"quest": THINGS, "complete": "kept"}, {"fellow": "sorrel", "do": "bond"}, {"msg": "\"They will go on wondering,\" says Sorrel. \"Let them. I have wondered about them for years.\""}]}]},
				"asked": {"onEnter": [{"setFlag": "sorrel_asked"}], "text": "\"I have been thinking,\" says Sorrel, \"that there are other hills with other herbs on them. I can shoot a coney at sixty paces, I eat very little for a hobbit, and nobody hears me coming.\" She waits a moment. \"This is me asking.\"",
					"options": _join("sorrel") + [{"text": "I walk alone for now."}]},
				"gran": {"text": "\"My gran taught me. Leaves by day, roots by night, and never the whole plant. She used to say that anybody can find a thing, but it takes manners to find it again next year.\"", "options": [{"text": "I should have liked her.", "next": "gran_2"}, {"text": "Let us go on."}]},
				"gran_2": {"text": "\"She would have looked at the mud on you,\" says Sorrel, \"and sighed. And then given you soup.\"", "options": [{"text": "Let us go on."}]},
				"perrin": {"text": "\"He was a sweet baby,\" she says. \"One forgets that they go on being people afterwards, and have debts.\" She thinks. \"I was so angry that I alphabetised my jars.\"", "options": [{"text": "Let us go on."}]},
			},
			[{"text": "Who taught you herbs?", "next": "gran"}, {"text": "How do you feel about Perrin?", "cond": {"quest": THINGS, "done": true}, "next": "perrin"}])},

	"farm_buyer": {"id": "farm_buyer", "speaker": "A Man by the wall",
		"entries": [{"cond": {"quest": THINGS, "stage": "farm"}, "node": "first"}, {"node": "gone"}],
		"nodes": {
			"first": {"text": "A big Man with a scarf over his ears gets up from a peat fire. Another keeps his seat, and his hand on something. \"Farm's taken,\" says the first. \"If you've come to sell, show it. If you've come to look, you've looked.\"",
				"options": [{"text": "You are buying stolen goods. Leave them, and go.", "asks": ["speech", 25], "effects": [{"setFlag": "farm_buyers_left"}, {"msg": "They look at each other, and at you, and at how far it is to Bree and its gate-wardens. \"Not worth a ham,\" says the one by the fire. They go off over the wet fields."}, {"quest": THINGS, "stage": "heap"}]},
					{"text": "I will buy it all back. (Pay 8 pennies)", "cond": {"minGold": 8}, "effects": [{"gold": -8}, {"setFlag": "farm_buyers_left"}, {"msg": "\"More than we gave,\" says the Man, counting. \"Come on, Dob, before it changes its mind.\""}, {"quest": THINGS, "stage": "heap"}]},
					{"text": "I have come to take it back. (Draw your weapon)", "effects": [{"setFlag": "farm_buyers_hostile"}, {"msg": "\"Up, Dob!\""}]},
					FAREWELL]},
			"gone": {"text": "\"Nothing here,\" says the Man.", "options": [FAREWELL]},
		}},

	"hannar": {"id": "hannar", "speaker": "Hannar",
		"entries": [{"cond": {"quest": HAMMER, "stage": "talk"}, "node": "haft"}, {"cond": {"fellow": "hannar", "is": "with"}, "node": "road"}, {"cond": {"fellow": "hannar", "is": "home"}, "node": "home"},
			{"cond": {"quest": HAMMER, "stage": "yard"}, "node": "yard"}, {"cond": {"quest": HAMMER, "stage": "tower"}, "node": "tower"}, {"node": "first"}],
		"nodes": _walking("hannar",
			"\"Speak up,\" says Hannar. \"There is an iron cap between us.\"",
			"Hannar has built a wall. It is a very small wall, and it holds up nothing, but every stone in it fits. \"The knee is better,\" he says. \"I had to do something.\"",
			"Hannar plants his axe, folds his hands on it, and becomes part of the landscape.",
			"\"I shall sit at that inn,\" says Hannar. \"It has no roof, no beer and no landlord. I have stayed at worse.\"",
			{
				"first": {"text": "A Dwarf sits on a fallen block with one leg stuck out stiffly before him, glaring at the ruin of the inn. \"No, I do not need help,\" he says before you have opened your mouth. A moment passes. \"Can you bend down?\"",
					"options": [{"text": "I can. What am I looking for?", "next": "brother"}, {"text": "What happened to your knee?", "next": "knee"}, FAREWELL]},
				"knee": {"text": "\"Your Road happened to it. In my grandfather's day there were flagstones.\" He raps the knee as if it had been insolent. \"It will do in a day or two. What am I to do about today?\"",
					"options": [{"text": "What needs doing today?", "next": "brother"}, FAREWELL]},
				"brother": {"text": "\"My brother Hannin came this way at midsummer with our father's hammer on his back, bound for the Blue Mountains. He never came. He would have slept here: he will sleep under anything with a lintel. If he was here he has cut his mark. We cannot help it. Look round the doors, will you? I am Hannar.\"",
					"options": [{"text": "I will look.", "effects": [{"quest": HAMMER, "stage": "yard"}]}, {"text": "Another time."}]},
				"yard": {"text": "\"Doors,\" says Hannar. \"Posts and lintels. A hammer in a ring, no bigger than a thumbnail. He was always vain about it.\"", "options": [FAREWELL]},
				"tower": {"text": "Hannar turns the red kerchief over. \"I have seen three of these on the Road, on three necks, by the broken tower. They have his hammer, then. They may have him.\" He gets up. It takes some time, and he looks at you as if you had better not have noticed. \"I am coming with you.\"",
					"options": _join("hannar") + [{"text": "Rest your knee. I will fetch it.", "effects": [{"msg": "\"Rest it,\" says Hannar bitterly, and sits down again."}]}]},
				"haft": {"text": "Hannar takes the hammer in both hands. He reads the marks along the haft, and then he reads them again. \"Thirty silver,\" he says. \"That is Hannin's own hand. He was not robbed. He sold it to them. Our father's hammer. He had a debt, and he did not tell me.\" The beard moves, and nothing comes out of it for a while. \"What does one do with that?\"",
					"options": [{"text": "Send it after him, and not one word of blame.", "effects": [{"take": "brother_hammer"}, {"quest": HAMMER, "complete": "sent"}, {"fellow": "hannar", "do": "bond"}, {"msg": "\"Not one word,\" says Hannar. \"That is harder than you think.\" He wraps the hammer in his own spare shirt."}]},
						{"text": "Keep it until he asks you for it himself.", "effects": [{"take": "brother_hammer"}, {"quest": HAMMER, "complete": "kept"}, {"fellow": "hannar", "do": "bond"}, {"msg": "\"To my face,\" says Hannar. \"Yes. And I will be a long time finding it in my pack.\""}]}]},
				"hands": {"text": "\"Hannin has the hands,\" says Hannar. \"I have the back. He would make a hinge, and I would carry the door. It suited us.\" He walks on a while. \"Nobody ever asks who carried the door.\"",
					"options": [{"text": "Who carried the door?", "next": "hands_2"}, {"text": "Let us go on."}]},
				"hands_2": {"text": "Hannar stops, and looks at you, and makes a noise like gravel in a bucket. It turns out to be a laugh.", "options": [{"text": "Let us go on."}]},
			},
			[{"text": "What is your brother like?", "next": "hands"}])},

	"tower_man": {"id": "tower_man", "speaker": "A Man in a red kerchief",
		"entries": [{"cond": {"quest": HAMMER, "stage": "tower"}, "node": "first"}, {"node": "gone"}],
		"nodes": {
			"first": {"text": "Three Men in red kerchiefs look up from a pot. The oldest wipes his spoon. \"You've a look of wanting something,\" he says. \"Everybody who climbs up here does.\"",
				"options": [{"text": "A Dwarf's hammer.", "next": "hammer"}, FAREWELL]},
			"hammer": {"text": "\"That?\" He nods at the corner. \"Bought and paid for, thirty silver, from a little fellow who couldn't look at it while he counted. We crack nuts with it. It's worth more than thirty to somebody, I dare say, or you'd not be here.\"",
				"options": [{"text": "It was their father's. You know what that is worth.", "asks": ["speech", 50], "effects": [{"setFlag": "tower_men_left"}, {"give": "brother_hammer"}, {"msg": "The old man looks at the hammer, and rubs his chin. \"I had a father,\" he says at last, as if it surprised him. \"Take it. We were moving on anyhow.\""}, {"quest": HAMMER, "stage": "talk"}]},
					{"text": "Here is what you gave for it, and a little over. (Pay 32 pennies)", "cond": {"minGold": 32}, "effects": [{"gold": -32}, {"setFlag": "tower_men_left"}, {"give": "brother_hammer"}, {"msg": "\"A pleasure,\" says the old man, and it seems to be."}, {"quest": HAMMER, "stage": "talk"}]},
					{"text": "It is worth your lives. (Draw your weapon)", "effects": [{"setFlag": "tower_men_hostile"}, {"msg": "The pot goes over."}]},
					FAREWELL]},
			"gone": {"text": "\"Nothing for you here,\" says the Man.", "options": [FAREWELL]},
		}},

	"saerwen": {"id": "saerwen", "speaker": "Saerwen",
		"entries": [{"cond": {"quest": WATCH, "stage": "talk"}, "node": "after"}, {"cond": {"fellow": "saerwen", "is": "with"}, "node": "road"}, {"cond": {"all": [{"quest": WATCH, "done": true}, {"flag": "saerwen_asked", "not": true}]}, "node": "asked"}, {"cond": {"fellow": "saerwen", "is": "home"}, "node": "home"},
			{"cond": {"quest": WATCH, "stage": "hold"}, "node": "busy"}, {"cond": {"quest": WATCH, "stage": "dusk"}, "node": "dusk"}, {"node": "first"}],
		"nodes": _walking("saerwen",
			"Saerwen turns her head a very little, to show that she hears. Her eyes stay on the skyline.",
			"\"All quiet,\" says Saerwen, and gets to her feet. There is dew on her cloak. \"I had begun to hear myself think. It is not a habit I wish to form.\"",
			"\"I will be here,\" says Saerwen. She does not say it as other people do.",
			"\"Then I will look to the steading,\" says Saerwen. \"You know where I am. Few can say so.\"",
			{
				"first": {"text": "A tall woman in a weather-stained grey cloak stands up out of what you took for a heap of stones. The sword at her side has been used, and cleaned. \"You walk loudly,\" she says, \"but not as if you had something to hide. What do you want in this house? It has had no roof for a thousand years.\"",
					"options": [{"text": "Only to look. Who are you?", "next": "who"}, {"text": "You look tired.", "next": "tired"}, FAREWELL]},
				"who": {"text": "\"Saerwen. In Bree they say Ranger, and move their chairs. I keep a watch on this piece of the Road, so that wool gets to market.\" She says it quite without bitterness. \"This is the ninth night, and there should have been two of us.\"",
					"options": [{"text": "What are you watching for?", "next": "wolves"}, FAREWELL]},
				"tired": {"text": "She considers this as if it were a report. \"Yes,\" she says. \"There should have been two of us, and the other was called south. I have slept in quarters of hours since the new moon.\"",
					"options": [{"text": "What are you watching for?", "next": "wolves"}, FAREWELL]},
				"wolves": {"text": "\"A pack, and one in it that is not a wolf as other wolves are. They come at night, a little nearer each time. They are learning how many I am.\" She looks you over, from the hands upward. \"Tonight it would be good if they counted two.\"",
					"options": [{"text": "They will. I will stand the watch with you.", "effects": [{"quest": WATCH, "stage": "dusk"}]}, {"text": "I cannot stay."}]},
				"dusk": {"text": "\"After dark,\" says Saerwen. \"Eat something first. Stand by the wall, not on it.\"", "options": [FAREWELL]},
				"busy": {"text": "\"Behind you,\" says Saerwen.", "options": [FAREWELL]},
				"after": {"text": "She wipes her sword twice, though it was clean after the first. \"I have a thing to ask that I have not asked for a long time,\" she says. \"Will you sit up two hours, while I sleep?\" And she lies down by the wall, and is gone like a lamp. When she wakes it is light. \"So,\" she says. \"That is what morning is like.\"",
					"options": [{"text": "It suits you.", "effects": [{"quest": WATCH, "complete": "held"}, {"fellow": "saerwen", "do": "bond"}, {"startDialogue": "saerwen"}]}, {"text": "Any time.", "effects": [{"quest": WATCH, "complete": "held"}, {"fellow": "saerwen", "do": "bond"}, {"startDialogue": "saerwen"}]}]},
				"asked": {"onEnter": [{"setFlag": "saerwen_asked"}], "text": "\"They will not come back this month,\" says Saerwen. \"And the captain's word was: go where you are most use. He left it to me to know where that is.\" She looks at you, along the Road, and at you.",
					"options": _join("saerwen") + [{"text": "Rest here. You have earned it."}]},
				"rangers": {"text": "\"What do we get for it?\" She thinks. \"Once, in Combe, a child gave me an apple. Her mother pulled her in and shut the door. I have been thinking about it for eleven years, and it was a good apple.\"",
					"options": [{"text": "Does it not make you angry?", "next": "rangers_2"}, {"text": "Let us go on."}]},
				"rangers_2": {"text": "\"They sleep,\" says Saerwen. \"They do not bar the shutters on the north side. Somebody's great-grandmother did, every night of her life. When I am angry I think about shutters.\"", "options": [{"text": "Let us go on."}]},
				"ridge": {"text": "\"The hunter from Archet?\" There is something at the corner of her mouth. \"I saw. He holds his breath too long, and he was afraid, and he stayed. You may tell him the first of these.\"", "options": [{"text": "I will tell him the last."}]},
			},
			[{"text": "What do Rangers get for their pains?", "next": "rangers"}, {"text": "Did you watch a farm at Archet this autumn, from the ridge?", "cond": {"quest": "archet_wolves", "done": true}, "next": "ridge"}])},

	"thavrel": {"id": "thavrel", "speaker": "Thavrel",
		"entries": [{"cond": {"quest": VERSES, "stage": "choose"}, "node": "song"}, {"cond": {"fellow": "thavrel", "is": "with"}, "node": "road"}, {"cond": {"fellow": "thavrel", "is": "home"}, "node": "home"},
			{"cond": {"quest": VERSES, "stage": "seek"}, "node": "asked"}, {"node": "first"}],
		"nodes": _walking("thavrel",
			"\"I was listening to that thrush,\" says Thavrel. \"He has a phrase of his father's, and has got it slightly wrong. It is better so.\"",
			"Thavrel sits on the terrace with her feet in the grass and a pen behind her ear. \"You have been gone an hour,\" she says, \"or a season. It smells of a season.\"",
			"Thavrel looks about for the best view, finds it, and settles down as if she had a hundred years.",
			"\"Then I go up to the valley,\" says Thavrel. \"I shall walk at night. The Road is so much itself at night.\"",
			{
				"first": {"text": "An Elf-woman in blue-grey is reading a slab of stone that lies in the grass, with her fingers. \"This says: mind the step,\" she tells you gravely. \"It is two thousand years old, and the step is gone. I am Thavrel. Do you like old words, or do you only fall over them?\"",
					"options": [{"text": "I like them well enough.", "next": "song_of"}, {"text": "What are you looking for?", "next": "song_of"}, FAREWELL]},
				"song_of": {"text": "\"There was a song the watchmen made, when the North-kingdom was young. Not a great song. They were cold, and bored, and a little afraid. They cut it in their towers, a verse in each of three. Every song of kings is written down in this house, and that one is not.\" She gets up. \"The rain is reading it now. I should like to be quicker than the rain.\"",
					"options": [{"text": "Then let us find it.", "effects": [{"quest": VERSES, "stage": "seek"}, {"startDialogue": "thavrel"}]}, {"text": "It is a long way to go for a song."}]},
				"asked": {"text": "\"The watch-tower under the Weather Hills, the broken tower in the Lone-lands, and the keep in the Trollshaws. They are old haunts of mine, but they were not old then.\" She has her bow already.",
					"options": _join("thavrel") + [{"text": "I will look for them myself, and tell you.", "effects": [{"msg": "\"Use your thumb,\" says Thavrel. \"Not your eyes.\""}]}]},
				"song": {"text": "She says the three verses over, softly, in the order they were cut. At the end there is a silence with a shape to it. \"If you read this, and no one stands here, then...\" She looks at you. \"Then what, do you think? And what shall we do with it?\"",
					"options": [{"text": "Write it down as it is, with the gap.", "effects": [{"quest": VERSES, "complete": "written"}, {"fellow": "thavrel", "do": "bond"}]},
						{"text": "\"...then stand here a while yourself.\"", "asks": ["lore", 25], "effects": [{"quest": VERSES, "complete": "mended"}, {"fellow": "thavrel", "do": "bond"}, {"msg": "Thavrel does not speak for a while. \"Yes,\" she says. \"That is what it said. Or it is what it says now.\""}]},
						{"text": "Leave it to the towers. They kept it this long.", "effects": [{"quest": VERSES, "complete": "left"}, {"fellow": "thavrel", "do": "bond"}]}]},
				"years": {"text": "\"I am not so old,\" says Thavrel. \"I have never seen the towers whole. I came late to everything, and mostly heard about it from people who sighed.\" She smiles. \"That is why I like the ones who cut words in stone. They were writing to me. They only did not know my name.\"", "options": [{"text": "Let us go on."}]},
			},
			[{"text": "How old are you, Thavrel?", "next": "years"}])},
	}

## For the end of the tale (core/ending.gd): what became of those who walked along.
static func what_became(s: QuestState) -> Array:
	var says := {
		"nat": "Nat Rushlight walked the edges of Bree-land for forty years with a bow on his back, and was home by dark whenever Will was counting.",
		"sorrel": "Sorrel Brockhouse had a garden at Staddle with herbs in it from the Havens to the Trollshaws, and people came from three villages to be told what was wrong with them.",
		"hannar": "Hannar and his brother built a bridge together in the Blue Mountains. It is said to be a very good bridge, and that they argued on it every day until it was finished.",
		"saerwen": "When the King's peace came to the North, Saerwen went to Combe and knocked at a door, and a grown woman opened it and gave her an apple.",
		"thavrel": "Thavrel stayed in Middle-earth longer than most of her house. The watchmen's song is still sung in the North, and nobody remembers that it was ever lost.",
	}
	return Fellows.ORDER.filter(func(id: String) -> bool: return Fellows.check(s, id, "bonded") or Fellows.check(s, id, "known")).map(func(id: String) -> String: return says[id])
