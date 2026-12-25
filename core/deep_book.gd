## The tale of the deep places under the ruined keep (core/deep_plan.gd): what the journal says, what the compass
## says, and what happens on the way down. Merged into core/quest_book.gd.
class_name DeepBook
extends RefCounted

const ID := "under_the_keep"
const QUESTS := {
	ID: {
		"title": "Under the Keep",
		"stages": {
			"cellars": "Under the ruined keep in the Trollshaws there is a stair, and somebody has swept it. Orcs have settled in the cellars. There are ways going on from there, west, east and north, and the air from the north one is wet.",
			"water": "Below the cellars lies a cistern as big as a hall, brim-full, that the men of the North-kingdom built. Across it an iron gate is held shut by the weight of the water. Three wheels stand on the rim, each with its sign. Whoever built it must have written down somewhere how it goes.",
			"hall": "The cistern has run dry and the iron gate has lifted. The way beyond it goes down again. Something at the bottom is breathing, slowly, like a bellows.",
			"up": "The troll under the keep will trouble nobody again. I should see what stands under the high seat, and look for the way out.",
		},
		"outcomes": {
			"slain": "I went down under the ruined keep to the very bottom, and killed the troll that lived in its great hall. A sword of the North-kingdom lay in a chest under the high seat. It had waited a long time for someone to need it.",
			"sunned": "I went down under the ruined keep to the very bottom, and there I pulled an old chain and let the sun in on a troll that had thought itself safe from it. The hall has a new pillar now, and I have a sword of the North-kingdom.",
		},
		"echoes": {
			"slain": {"after_days": 6, "text": "A Dwarf on the Road says the orcs have left the hills round the ruined keep. They quarrelled over who was to go down and look, he heard, and nobody won."},
			"sunned": {"after_days": 6, "text": "Two Elves on the Road have been to see the hall under the ruined keep, with the sun standing in it at noon. They say the troll looks surprised. They say it kindly."},
		},
	},
}
const TASKS := {
	ID: {"cellars": ["Find the way on from the cellars", "trollshaw_keep"], "water": ["Learn how the cistern's wheels are turned", "trollshaw_keep"],
		"hall": ["See what is breathing at the bottom", "trollshaw_keep"], "up": ["Look under the high seat in the great hall", "trollshaw_keep"]},
}
const TRIGGERS := [
	{"on": "enter", "key": "deep_stair", "cond": {"quest": ID, "notStarted": true}, "effects": [{"quest": ID, "stage": "cellars"}, {"msg": "The stair goes down into the smell of smoke and old meat."}]},
	{"on": "enter", "key": "deep_cistern", "cond": {"quest": ID, "stage": "cellars"}, "effects": [{"quest": ID, "stage": "water"}]},
	{"on": "drained", "key": "deep_cistern", "cond": {"quest": ID, "stage": ["cellars", "water"]}, "effects": [{"quest": ID, "stage": "hall"}]},
	{"on": "fell", "key": "deep_troll", "cond": {"flag": "deep_sunned", "not": true}, "effects": [{"quest": ID, "stage": "up"}]},
	{"on": "sunned", "key": "deep_troll", "effects": [{"setFlag": "deep_sunned"}, {"quest": ID, "stage": "up"}]},
	{"on": "pickup", "key": "deep_sword", "cond": {"all": [{"flag": "deep_sunned"}, {"quest": ID, "stage": "up"}]}, "effects": [{"quest": ID, "complete": "sunned"}]},
	{"on": "pickup", "key": "deep_sword", "cond": {"quest": ID, "stage": "up"}, "effects": [{"quest": ID, "complete": "slain"}]},
]
