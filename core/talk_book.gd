## What the folk of Bree say when you talk to them (stage 5: the talk page and its rules; the
## story's own people and quests come in stage 6). Original writing, set in Bree-land; it speaks of
## what is really out there in the game now: the brigands on the Road and the wolves to the west.
## Each townsperson gets one meant for their kind (a hobbit talks like a hobbit) by their index.
class_name TalkBook
extends RefCounted

## Given names and Bree family names for the townsfolk, by kind.
const NAMES := {
	"man": ["Hal Appledore", "Tobin Thistlewool", "Ned Heathertoes", "Oswin Ferny"],
	"man_f": ["Wenna Goatleaf", "Mag Appledore", "Elsa Rushlight", "Bettony Mugwort"],
	"hobbit": ["Milo Brockhouse", "Dando Banks", "Ponto Tunnelly", "Wilcome Sandheaver"],
	"hobbit_f": ["Posy Tunnelly", "Lily Burrows", "Marigold Banks", "Rosa Brockhouse"],
}

const TALKS := [
	{
		"kinds": ["man"],
		"hello": "Evening, stranger. You've the look of someone who walked the Road a long way.",
		"goodbye": "Good night to you.",
		"farewell": "Mind how you go. Keep to the lit side of the street.",
		"start": ["road", "town", "work"],
		"topics": {
			"road": {"ask": "Is the Road safe to the west?",
				"say": "Safe as it ever is, which is to say not very. There's a band camped off the verge between here and the old milestone. They call it a toll. I call it robbery.",
				"then": ["band", "fight"]},
			"band": {"ask": "Who are they, this band?",
				"say": "Four men, maybe more. Not Bree-folk, I'll swear to that. They came up from the south in the summer and nobody has sent them packing."},
			"fight": {"ask": "Has anyone tried to drive them off?",
				"say": "The watch? They keep the gates, not the Road. A body who could handle a blade might do us all a kindness. Not that I'm asking."},
			"town": {"ask": "Tell me about Bree.",
				"say": "Big folk and little folk under one hill, and we get along better than most. The inn is the heart of it. Everything said in Bree is said there first."},
			"work": {"ask": "What do you do here?",
				"say": "Carting, mostly. Barrels to the inn, wool out to the Staddle farms. Not much carting lately, with the Road the way it is."},
		},
	},
	{
		"kinds": ["man"],
		"hello": "Oh! You gave me a start. Not many walk in off the Road with a bow on their back.",
		"goodbye": "I'll let you be.",
		"farewell": "Go carefully, then.",
		"start": ["wolves", "news", "inn"],
		"topics": {
			"wolves": {"ask": "Have you heard wolves at night?",
				"say": "Heard them? My sister lost three sheep before the leaves turned. They den out west where the land drops toward the marsh. Hungry this year, and bold.",
				"then": ["fire", "sheep"]},
			"fire": {"ask": "How do folk keep them off?",
				"say": "Fire, mostly. A wolf won't stand near a good blaze, and a loud voice sends them back a pace or two. But only a pace or two."},
			"sheep": {"ask": "Could the sheep be got back?",
				"say": "Got back? There's nothing left to get back. No, it's the next lot I worry for.",
				"rules_out": []},
			"news": {"ask": "Any news in town?",
				"say": "Only that there's no news, and folk don't like it. Fewer travellers on the Road than any year I remember. Something keeps them off it, and it isn't just wolves."},
			"inn": {"ask": "Where can I find a bed?",
				"say": "The inn, up by the Road where it bends. Warm fire, honest ale, and more talk than you'll want."},
		},
	},
	{
		"kinds": ["hobbit"],
		"hello": "Well met! You're a tall one. Are you staying long, or only passing through?",
		"goodbye": "I must be going.",
		"farewell": "Come back when you've a story to tell!",
		"start": ["passing", "hobbits"],
		"topics": {
			"passing": {"ask": "Only passing through.",
				"say": "Pity. Passing folk never stop to hear the good gossip. Well, if you're going east, don't drink from the marsh-pools.",
				"rules_out": ["staying"]},
			"staying": {"ask": "I may stay a while.",
				"say": "Then you'll want to know who bakes the best bread, and who waters their ale. I'll tell you both for the price of a pipe-fill.",
				"rules_out": ["passing"]},
			"hobbits": {"ask": "I didn't expect to meet hobbits here.",
				"say": "We were here long before the big folk built their walls, or so my grandmother said. Most of us live up the hill and over in Staddle. We like it quiet.",
				"then": ["shire"]},
			"shire": {"ask": "Are you from the Shire?",
				"say": "Bless you, no. Shire-folk think we're half wild for living among big people. And we think they're half asleep. It works out."},
		},
	},
]

## The talk for townsperson `i` of kind `kind` ("man" for the race of Men, or "hobbit"), with a
## name that fits them filled in as `who`.
static func for_person(i: int, kind: String, female := false) -> Dictionary:
	var names: Array = NAMES.get(kind + ("_f" if female else ""), NAMES["man"])
	var fits: Array = TALKS.filter(func(t): return kind in t.get("kinds", []))
	if fits.is_empty():
		fits = TALKS
	var d: Dictionary = fits[i % fits.size()].duplicate(true)
	d["who"] = names[i % names.size()]
	return d
