## What the folk of Bree say when you talk to them (stage 5: the talk page and its rules; the
## story's own people and quests come in stage 6). Original writing, set in Bree-land; it speaks of
## what is really out there in the game now: the brigands on the Road and the wolves to the west.
## Each townsperson gets one meant for their kind (a hobbit talks like a hobbit) by their index.
class_name TalkBook
extends RefCounted

## Given names and Bree family names for the townsfolk, by kind.
const NAMES := {
	"man": ["Hal Appledore", "Tobin Thistlewool", "Ned Heathertoes", "Oswin Ferny", "Will Thornbush", "Rafe Mugwort", "Cuthbert Heathertoes", "Jem Pickthorn", "Alder Rushlight", "Harding Goatleaf", "Perkin Butterwick", "Ned Pickthorn", "Osgar Thistlewool"],
	"man_f": ["Wenna Goatleaf", "Mag Appledore", "Elsa Rushlight", "Bettony Mugwort", "Hesper Thistlewool", "Joan Thornbush", "Tilda Heathertoes", "Avis Pickthorn", "Maud Butterwick", "Nell Rushlight", "Ada Goatleaf", "Kit Appledore", "Sorrel Pickthorn"],
	"hobbit": ["Milo Brockhouse", "Dando Banks", "Ponto Tunnelly", "Wilcome Sandheaver", "Hob Underhill", "Largo Tunnelly", "Tolman Burrows", "Bunce Banks"],
	"hobbit_f": ["Posy Tunnelly", "Lily Burrows", "Marigold Banks", "Rosa Brockhouse", "Daisy Underhill", "Myrtle Sandheaver", "Pansy Burrows", "Ruby Banks"],
	# The Shire's own hobbits (made-up folk of old Shire families, none from the books).
	"shire": ["Polo Puddifoot", "Wilcar Greenhand", "Rudi Hornblower", "Marl Goodbody", "Odger Noakes", "Jago Bunce", "Wat Sandyman", "Perrin Chubb", "Hamnet Burrows", "Bodger Grubb", "Tully Goodenough", "Corin Bracegirdle", "Nob Proudfoot", "Alfric Twofoot"],
	"shire_f": ["Clover Hornblower", "Tansy Noakes", "Saffron Greenhand", "Bryony Chubb", "Sorrel Goodbody", "Hazel Bunce", "Teasel Puddifoot", "Betony Burrows", "Fern Grubb", "Marjoram Twofoot", "Celery Goodenough", "Damson Proudfoot", "Linnet Bracegirdle", "Yarrow Sandyman"],
	# Elves of Rivendell (made-up names, none from the books).
	"elf": ["Faelon", "Taeron", "Lathron", "Galadon", "Merenir", "Thavron", "Orodir", "Nestadion", "Calardir", "Rhosgar", "Erthor", "Maenor", "Belegorn", "Hallasdir", "Ivoron", "Maegor", "Tavoron"],
	"elf_f": ["Nimlothel", "Eirien", "Laerwen", "Sereniel", "Gwaeleth", "Tathariel", "Mirethel", "Idhrenniel", "Rosseth", "Celebwen", "Fainel"],
}

const TALKS := [
	{
		"kinds": ["man"],
		"hello": "Well now, a stranger. You've the look of someone who walked the Road a long way.",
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

const SHIRE_TALKS := [
	{
		"kinds": ["shire"],
		"hello": "Good morning! Or is it afternoon already? You're a long way from wherever big folk come from.",
		"goodbye": "Well, I'll not keep you.",
		"farewell": "Mind the hedges, and shut every gate behind you.",
		"start": ["bag_end", "news", "inn"],
		"topics": {
			"bag_end": {"ask": "Who lives in the hole at the top of the Hill?",
				"say": "Bag End? That was the Bagginses' since before my grandad's time. Young Mr Frodo sold it this autumn, to the Sackville-Bagginses of all people, and took himself off to Buckland. Folk are still talking about it.",
				"then": ["bilbo"]},
			"bilbo": {"ask": "Was there not an older Baggins?",
				"say": "Old Mr Bilbo. He gave a party in that field, the grandest you ever saw, made a speech, and then he was gone. Clean gone, in front of everyone. Mad as a hatter, some say. I say he was the best neighbour a body could want."},
			"news": {"ask": "Any news in the Shire?",
				"say": "There were riders in black on the roads this autumn, asking at every door for Baggins. Nasty, sniffing sort of folk. Nobody told them anything, I'm glad to say. Not much, anyway."},
			"inn": {"ask": "Where can a traveller get a drink?",
				"say": "The Green Dragon, over at Bywater on the Road. Good beer and better talk, and nobody minds a stranger if he pays."},
		},
	},
	{
		"kinds": ["shire"],
		"hello": "Oh, hello. I don't think I know your face. Not from Michel Delving, are you? No, I'd have heard.",
		"goodbye": "I've a pie in the oven.",
		"farewell": "Go carefully. And if you pass the Water, the mushrooms are best on the far side.",
		"start": ["lotho", "family", "outside"],
		"topics": {
			"lotho": {"ask": "Who owns the land round here?",
				"say": "More of it every month is young Lotho Sackville-Baggins's. Buying up farms and mills with money nobody can account for, and sending wagons of pipe-weed off south. My father says no good will come of it.",
				"then": ["south"]},
			"south": {"ask": "Where do the wagons go?",
				"say": "South, down the Greenway, and that's all anybody knows. The drivers aren't Shire-folk and they don't stop for a pint, which tells you something."},
			"family": {"ask": "Have you a big family?",
				"say": "Only nine of us in the hole now, since my eldest sister married a Bolger. It's terribly quiet. You can hear yourself think, which I don't care for."},
			"outside": {"ask": "Have you ever been outside the Shire?",
				"say": "Me? I went to Bree once, and once was plenty. Big folk everywhere, and none of them could tell a decent cheese from a cartwheel."},
		},
	},
	{
		"kinds": ["shire"],
		"hello": "Afternoon. You'll be wanting the Road, I expect. Everyone who looks like you is wanting the Road.",
		"goodbye": "Off you go, then.",
		"farewell": "Safe home, wherever that is.",
		"start": ["buckland", "road", "bounders"],
		"topics": {
			"buckland": {"ask": "What are the folk of Buckland like?",
				"say": "Queer, some would say. They go boating on the river and live right up against the Old Forest with only a hedge between. The Brandybucks are decent enough, mind, for folk who know which end of a boat floats."},
			"road": {"ask": "Is the Road quiet?",
				"say": "Quieter than it was. More strangers than there used to be, going west to the Havens, or so they say. Dwarves, mostly, and they never stop to talk."},
			"bounders": {"ask": "Who keeps the borders?",
				"say": "The Bounders, though there's more of them walking the borders this year than I can remember. The Thain's folk don't say why. They don't need to, with strange folk prowling about the edges of the Shire."},
		},
	},
]

## The Elves of Elrond's house, in the autumn and winter of the tale.
const ELF_TALKS := [
	{
		"kinds": ["elf"],
		"hello": "Welcome, traveller. You have found the way down, then. Not many do unless they are looked for.",
		"goodbye": "I will walk on.",
		"farewell": "Go in peace, and rest while you may.",
		"start": ["house", "valley", "song"],
		"topics": {
			"house": {"ask": "What is this house?",
				"say": "The house of Elrond. Some call it the last homely house, for east of here there are only the mountains. Eat, sleep, tell a tale, or only sit and think. It is good for all of them.",
				"then": ["fire"]},
			"fire": {"ask": "Where are the tales told?",
				"say": "In the hall where the fire is never let die. You will find it full in the evening, and quiet at any other hour."},
			"valley": {"ask": "How is it so hard to find?",
				"say": "The moor hides it. You think you see all the land before you, and then it opens at your feet. The river has been cutting it since before I can remember, and I remember a good while."},
			"song": {"ask": "I heard singing in the trees.",
				"say": "You will hear it again. We sing at most things here. It need not mean that we are merry, though we often are."},
		},
	},
	{
		"kinds": ["elf"],
		"hello": "A Bree-lander, by your speech. You have walked far.",
		"goodbye": "I will not keep you.",
		"farewell": "May the road be kind to you.",
		"start": ["guests", "road", "years"],
		"topics": {
			"guests": {"ask": "You have many guests, it seems.",
				"say": "More than in any year I recall. Dwarves from the East, a lord of Men from the far South, and hobbits, who ask what is for supper. They came unbidden, and all in the same days. I do not think that is chance."},
			"road": {"ask": "Is the Road safe?",
				"say": "Safer than it was a month ago. The river rose, and those who hunted by the Ford are gone for now. For now, I say. I would not walk it alone at night."},
			"years": {"ask": "How long have you lived here?",
				"say": "I helped to plant the oldest tree in the orchard, and its grandmother too. Ask me something with a shorter answer."},
		},
	},
]
const ELF_SAYS := {
	"smith": "Mending a blade. An old one, and patient. It has waited longer for this than you have been alive.",
	"gardener": "Putting the garden to bed. Athelas and thyme here, roses there. They sleep better if one tells them that spring will come.",
	"picker": "Gathering the last apples. The cooks have plans for them, and so, I think, have the hobbits.",
	"sweeper": "Sweeping leaves from the step. They fall, I sweep, and neither of us is in a hurry.",
	"old": "Listening to the water. It says much the same as it did yesterday, but it says it well.",
	"stroller": "Walking, and making a verse as I go. It wants one more line. It has wanted it since midsummer.",
	"piper": "Trying over an air for this evening. Come to the hall when the lamps are lit, and hear if I have mended the end of it.",
}

## What each trade says when asked what they are about (core/day_plan.gd's trades).
const TRADE_SAYS := {
	"innkeeper": "Keeping this house, as my father did, and his. Sit where you like. The beer's drawn cool, the fire's free, and if a song starts, you're not obliged to know the words.",
	"smith": "Shoeing-nails, today. A hundred of them, and every one goes to a horse that will throw it by Yule. Mind the sparks.",
	"seller": "Selling, if you're buying. Up before the birds to lay it all out, and home when it's gone, or when my feet are.",
	"gatekeeper": "Minding the gate. It wants minding more than it used to. In by day, whoever you are, but after dark I'll have your name and your business.",
	"watchman": "Going my rounds. Gate to gate with a lantern till I'm relieved. Nothing ever happens, and I'd like it to stay that way.",
	"woodcutter": "Splitting logs against the winter. Oak warms you twice, they say. I'm on the first time.",
	"washer": "Washing. There's nine in our house and not one of them can walk round a puddle.",
	"water": "Fetching water. Two pails up and two pails back, and then the pot's boiled dry and off I go again.",
	"carrier": "Carrying. Flour, oats, turnips, whatever's in the sack. It all weighs the same by evening.",
	"sweeper": "Keeping the step clean. The leaves come down faster than I can sweep, but you have to show them you're trying.",
	"gardener": "Seeing to the beds. Last of the roots to lift, and then the ground wants turning before the frost has it.",
	"picker": "Getting the apples in. Leave them a week and the wasps have had the best of them.",
	"shopper": "Buying a few things in. Bread, greens, and all the news, which costs nothing and is worth about that.",
	"old": "Sitting. I've done my share of the other thing. From here I see who goes by, and who with.",
	"stroller": "Nothing much, and I'm nearly done with it. A turn about the place does you good.",
	"passer": "An errand, end to end of the street and back. I've been stopped four times already, and I liked it every time.",
	"piper": "Taking the air till evening. Then I play, by the door where folk sit. A copper's welcome, a kind word will do.",
	"fisher": "Fishing. There's an old pike down there who knows me by name. I'll have him one of these years.",
}

## The children (core/day_plan.gd's "child"): quick, busy, and not much interested in you.
const CHILD_TALKS := [
	{
		"hello": "You're it! ... Oh. You're not playing.",
		"goodbye": "I have to go. They'll say I've stopped.",
		"farewell": "Bye!",
		"start": ["game", "often", "supper"],
		"topics": {
			"game": {"ask": "What are you playing?",
				"say": "Wolves. One's the wolf and the rest are sheep, and if the wolf gets you, you're a wolf too. It ends when everybody's a wolf. Then we do it again."},
			"often": {"ask": "Do you play here every day?",
				"say": "When it's dry. When it's wet we play in the barn, till we're turned out of it."},
			"supper": {"ask": "Shouldn't you be at home?",
				"say": "Not till the lamps are lit. That's the rule. I can see the lamp from here and it isn't."},
		},
	},
	{
		"hello": "Are you a real traveller? You've got the dust.",
		"goodbye": "It's my turn now.",
		"farewell": "Mind the puddle!",
		"start": ["far", "find", "chores"],
		"topics": {
			"far": {"ask": "How far have you been?",
				"say": "To the end of the lane, and past it, twice. There's another lane. I haven't told anybody."},
			"find": {"ask": "Found anything good today?",
				"say": "A feather, a snail with nobody in it, and a nail. I gave the smith the nail and he said he was much obliged."},
			"chores": {"ask": "No work to do?",
				"say": "I've fed the hens. I've fed them twice, because they said I hadn't."},
		},
	},
	{
		"hello": "Shh. I'm hiding. Stand there, you're wide.",
		"goodbye": "Don't look at me when you go. They'll see where you looked.",
		"farewell": "You never saw me.",
		"start": ["who", "animals", "grow"],
		"topics": {
			"who": {"ask": "Who are you hiding from?",
				"say": "All of them. I've been hiding a long time. I think I'm winning, or else they've gone in."},
			"animals": {"ask": "Seen any animals about?",
				"say": "There's a hedgehog comes out after dark. You have to sit very still. I can do it for as long as you can count to ten, if you count fast."},
			"grow": {"ask": "What will you be when you're grown?",
				"say": "Tall, mostly. After that I'll see."},
		},
	},
]

## The talk for townsperson `i` of kind `kind` ("man" for the race of Men, or "hobbit"), with a
## name that fits them filled in as `who`; past the end of the names, a given name from one and a
## family from another. Someone with a trade can be asked about it.
## (`town`: where they are, for what is sold there: core/traders.gd).
static func for_person(i: int, kind: String, female := false, trade := "", town := "") -> Dictionary:
	if trade == "child":
		var c: Dictionary = CHILD_TALKS[i % CHILD_TALKS.size()].duplicate(true)
		c["who"] = name_of(i, kind, female)
		return c
	var fits: Array = (TALKS + SHIRE_TALKS + ELF_TALKS).filter(func(t): return kind in t.get("kinds", []))
	if fits.is_empty():
		fits = TALKS
	var d: Dictionary = fits[i % fits.size()].duplicate(true)
	d["who"] = name_of(i, kind, female)
	var says: Dictionary = ELF_SAYS if kind == "elf" else TRADE_SAYS
	if says.has(trade):
		d.topics["trade"] = {"ask": "What are you about?", "say": says[trade]}
		d.start = ["trade"] + d.start.filter(func(q): return q != "work")
	d["shop"] = Traders.shop_of(trade, town) if town != "" else ""
	return d

## How they greet one who is not a Man, by who greets and what the hero is.
const GREETS := {
	"man": {"hobbits": ["Mind where I'm walking, or rather, mind where you are. Not one of ours, are you? Staddle, perhaps?", "Evening, little master. That's a deal of steel for somebody your size."],
		"dwarves": ["A Dwarf, by himself? Your folk mostly go by in dozens, and never stop.", "Good day to you, Master Dwarf. If it's the Road west you want, you're on it."],
		"elves": ["Oh! I beg your pardon. We don't see your kind in the street. Not by daylight.", "Well, I never. My old mother said the Fair Folk still passed by. I told her she was dreaming."]},
	"hobbit": {"hobbits": ["Well met! Now whose are you? I thought I knew every hobbit under this hill.", "There you are! No, you're not who I took you for. All the same, well met."],
		"dwarves": ["Good day, Master Dwarf! I like your beard. I'd never have the patience.", "Well met! Are you going east or west? It's always one or the other, with Dwarves."],
		"elves": ["Oh my. Oh, my stars. Good day. Is it good day, that one says to Elves?", "I shan't be believed at supper. Would you mind standing there a moment longer?"]},
	"shire": {"hobbits": ["Good morning! From Bree, are you? You can always tell. It's the way you look over your shoulder.", "Hullo! I don't know your face, and I know most of them. A Bree hobbit? Well, well."],
		"dwarves": ["Good morning, Master Dwarf. If it's old Mr Bilbo you want, you're seventeen years late.", "Afternoon! Another Dwarf for the mountains, is it? The Road's down there."],
		"elves": ["Good gracious. Sam Gamgee always said, and we always laughed.", "Oh! Good morning, sir or madam. Are you... do you... would you like some seed-cake?"]},
	"elf": {"hobbits": ["Another hobbit! The kitchens will be glad. They have learned to cook for you people.", "Welcome, small traveller. You came the whole way on those feet? I am glad to know them."],
		"dwarves": ["Welcome, Dwarf of the Blue Mountains. The house is open to you, and the quarrel is older than either of us.", "You came down the path without a word about the stonework. I take it that you approve."],
		"elves": ["You are not of this house, and yet I would know you for one of us across the whole valley. Sit, and tell me which shore you know.", "Welcome, kinsman of the road. Not many of us still go on foot among Men."]},
}
static func to_hero(d: Dictionary, people: String, nth := 0) -> Dictionary:
	var kinds: Array = d.get("kinds", [])
	var says: Array = [] if kinds.is_empty() else GREETS.get(kinds[0], {}).get(people, [])
	return d if says.is_empty() else d.merged({"hello": says[nth % says.size()]}, true)

static var _names := {}
static func name_of(i: int, kind: String, female := false) -> String:
	var key := kind + ("_f" if female else "")
	if not NAMES.has(key):
		key = "man"
	if not _names.has(key):
		var all: Array = NAMES[key].duplicate()
		var n := all.size()
		for off in range(1, n):
			for k in n:
				if not " " in all[k]:      # (Elves go by one name)
					continue
				var mixed := "%s %s" % [String(all[k]).get_slice(" ", 0), String(all[(k + off) % n]).get_slice(" ", 1)]
				if not mixed in all:
					all.append(mixed)
		_names[key] = all
	return _names[key][i % _names[key].size()]
