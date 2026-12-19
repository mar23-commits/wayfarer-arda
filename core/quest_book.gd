## The quests, talk and world triggers of chapter 1 (Bree-land, 3018), carried over from the old
## game (Marcus's own Wayfarer) and reworked for the open world (docs: the chapter 1 plan).
## Data only: QuestState runs the stages and endings, Dialogue runs the talk.
class_name QuestBook
extends RefCounted

const Q := "chetwood_thieves"

const QUESTS := {
	"chetwood_thieves": {
		"title": "Trouble on the Archet Road",
		"stages": {
			"start": "Barliman Butterbur asked me to recover a strongbox stolen from Wat Thistlewool, a carter, by ruffians on the Archet road through the Chetwood. Wat is in the common-room nursing his head; he may know more. The road east out of Bree leads to the Chetwood.",
			"camp_known": "I have a good idea where the ruffians are camped: an old woodcutters' clearing on the east side of the Chetwood.",
			"found_camp": "I found the ruffians' camp in the Chetwood. Their leader is a scarred southerner named Ulbert. The strongbox must be somewhere in the camp.",
			"have_box": "I have Wat's strongbox. I should bring it back to Barliman at the Prancing Pony.",
		},
		"outcomes": {
			"returned_fought": "I returned the strongbox to Barliman. Ulbert is dead, and his men are scattered. Barliman was very grateful.",
			"returned_spared": "I returned the strongbox to Barliman. Ulbert and his men left the Chetwood alive. I may not have seen the last of them.",
			"returned_stolen": "I slipped into the camp, took the strongbox from under the ruffians' noses and returned it to Barliman. Ulbert never knew who did it.",
			"returned_escaped": "I grabbed the strongbox from under the ruffians' noses and ran for it. Barliman has his money back, but Ulbert and his men are still out there, and they know my face.",
			"sold_out": "I took Ulbert's money and told no one where the strongbox went. Barliman will never know, but I will.",
		},
		# What you did comes back later (spec section 6: every ending has an echo).
		"echoes": {
			"returned_fought": {"after_days": 3, "text": "A carter from Archet stops you on the Road. \"You're the one who cleared the Chetwood. Wat says there's a cheese waiting for you at his door, and his wife won't hear otherwise.\""},
			"returned_spared": {"after_days": 4, "text": "On the Road east you pass a man with a scarred face going the other way. Ulbert. He touches his hood to you and does not stop. Further on, someone has cut a mark into a milestone: a hand, like the one on the southern coin."},
			"returned_stolen": {"after_days": 3, "text": "In the Pony's common-room a southerner is asking who robbed Ulbert's camp. Nobody knows. Nob catches your eye over the mugs and says nothing at all."},
			"returned_escaped": {"after_days": 2, "text": "Three of Ulbert's men are waiting by the Road where it bends, and this time they have brought friends."},
			"sold_out": {"after_days": 5, "text": "Wat Thistlewool has sold his cart. \"Couldn't pay for the barley without the box,\" he tells anyone who'll listen. \"Couldn't pay for anything.\" Barliman buys his beer from Staddle now."},
		},
	},
}

const BOX_GIVEN := [{"give": "strongbox"}, {"quest": "chetwood_thieves", "stage": "have_box"}, {"setFlag": "ulbert_spared"}, {"msg": "Ulbert's men gather their things and melt into the trees."}]

const DIALOGUES := {
	"barliman": {"id": "barliman", "speaker": "Barliman Butterbur",
		"entries": [{"cond": {"quest": Q, "done": true}, "node": "thanks"},
			{"cond": {"all": [{"quest": Q, "done": false}, {"hasItem": "strongbox"}]}, "node": "return"},
			{"cond": {"quest": Q, "done": false}, "node": "progress"},
			{"cond": {"flag": "met_barliman"}, "node": "again"},
			{"node": "first"}],
		"nodes": {
			"first": {"onEnter": [{"setFlag": "met_barliman"}],
				"text": "\"Welcome to the Prancing Pony, welcome! Barliman Butterbur, at your service. A room? A meal? A pint? We have plenty of all three, and the best beer this side of the Brandywine, though I say it myself. Nob! Now where has that hobbit got to...\"",
				"options": [{"text": "What news in Bree?", "next": "news"},
					{"text": "You seem worried about something.", "next": "worry", "cond": {"quest": Q, "notStarted": true}},
					{"text": "Farewell."}]},
			"again": {"text": "\"Back again, {name}? What can I do for you? Quickly now, I've three things on the fire and Nob's let the fourth go out.\"",
				"options": [{"text": "What news in Bree?", "next": "news"},
					{"text": "You seem worried about something.", "next": "worry", "cond": {"quest": Q, "notStarted": true}},
					{"text": "Farewell."}]},
			"news": {"text": "\"News? There's always news in Bree, if you listen. More dwarves on the Road than usual, all going east and none saying why. Rangers about, as ever, and nobody knows their business. And strange folk up from the South these last weeks, asking questions. I don't like the look of them, but their money's as good as anyone's.\"",
				"options": [{"text": "Tell me about the Rangers.", "next": "rangers"}, {"text": "Tell me about Bree itself.", "next": "bree"}, {"text": "Farewell."}]},
			"rangers": {"text": "\"Rangers? Wanderers from the wild, grim folk, and they keep to themselves. That one in the corner they call Strider. Comes and goes as he pleases, and walks faster on those long legs than a horse can trot. I can't say I trust him, but I've never known him to make trouble in my house.\"",
				"options": [{"text": "Tell me about Bree itself.", "next": "bree"}, {"text": "Farewell."}]},
			"bree": {"text": "\"Bree's the oldest place there is, if you ask a Bree-lander. Big Folk and Little Folk, living side by side, and nobody minding. Staddle and Combe and Archet are ours too, though Archet folk would argue the point. The Road brings everybody through here sooner or later.\"",
				"options": [{"text": "Tell me about the Rangers.", "next": "rangers"}, {"text": "Farewell."}]},
			"worry": {"text": "\"Worried? Me? Well... since you ask. Wat Thistlewool, who brings me barley from Archet, was set upon in the Chetwood two days back. A pack of ruffians beat him and took his strongbox, with my payment for the whole season's barley inside. The watch says it's Archet's business. Archet says it's mine. And not one soul in Bree will go into that wood after them.\"",
				"options": [{"text": "I will get it back for you.", "next": "accept", "effects": [{"quest": Q, "stage": "start"}]},
					{"text": "What would it be worth to you?", "next": "reward"},
					{"text": "Farewell."}]},
			"reward": {"text": "\"Twenty silver pennies, and a bed under my roof whenever you need one, free. And my thanks, which count for something in Bree, whatever some folk say.\"",
				"options": [{"text": "Then I will do it.", "next": "accept", "effects": [{"quest": Q, "stage": "start"}]}, {"text": "Farewell."}]},
			"accept": {"text": "\"Will you? Bless you! Talk to Wat first. He's in the common-room feeling sorry for himself, and he'll tell you where it happened. The road to Archet runs east into the Chetwood. Be careful. Those are no common thieves, by Wat's account.\"",
				"options": [{"text": "Farewell."}]},
			"progress": {"text": "\"Any luck with those ruffians? Wat's still about if you need him. Mind yourself in that wood.\"",
				"options": [{"text": "What news in Bree?", "next": "news"}, {"text": "Farewell."}]},
			"return": {"text": "\"Is that... it is! Wat's strongbox, with his mark on the lid! Well, I never. Tell me how you managed it!\"",
				"options": [
					{"text": "Their leader, Ulbert, is dead. His men scattered.", "cond": {"flag": "ulbert_dead"},
						"effects": [{"take": "strongbox"}, {"gold": 25}, {"setFlag": "bree_friend"}, {"quest": Q, "complete": "returned_fought"}], "next": "paid"},
					{"text": "I slipped in and took it while they weren't looking.", "cond": {"all": [{"flag": "stole_strongbox"}, {"flag": "ulbert_dead", "not": true}, {"flag": "ulbert_spared", "not": true}, {"flag": "seen_stealing", "not": true}]},
						"effects": [{"take": "strongbox"}, {"gold": 25}, {"setFlag": "bree_friend"}, {"quest": Q, "complete": "returned_stolen"}], "next": "paid"},
					{"text": "I persuaded them to give it up. They have left the Chetwood.", "cond": {"all": [{"flag": "ulbert_dead", "not": true}, {"flag": "ulbert_spared"}]},
						"effects": [{"take": "strongbox"}, {"gold": 20}, {"setFlag": "bree_friend"}, {"quest": Q, "complete": "returned_spared"}], "next": "paid"},
					{"text": "I snatched it from their camp and outran them.", "cond": {"all": [{"flag": "ulbert_dead", "not": true}, {"flag": "ulbert_spared", "not": true}, {"any": [{"flag": "stole_strongbox", "not": true}, {"flag": "seen_stealing"}]}]},
						"effects": [{"take": "strongbox"}, {"gold": 20}, {"setFlag": "bree_friend"}, {"quest": Q, "complete": "returned_escaped"}], "next": "paid"}]},
			"paid": {"text": "\"Here, as I promised, and gladly given. And remember: there's a bed for you here any night, no charge. I'll tell Wat the good news. Nob! NOB! Beer for my friend here, and be quick!\"",
				"options": [{"text": "Farewell."}]},
			"thanks": {"text": "\"{name}! Whatever you need, you've only to ask. The whole of Bree has heard how you sorted out those ruffians, and that's good for my trade too.\"",
				"options": [{"text": "What news in Bree?", "next": "news"}, {"text": "Farewell."}]},
		}},
	"wat": {"id": "wat", "speaker": "Wat Thistlewool",
		"entries": [{"cond": {"quest": Q, "done": true}, "node": "done"}, {"cond": {"quest": Q, "done": false}, "node": "info"}, {"node": "grumble"}],
		"nodes": {
			"grumble": {"text": "The carter glares at you from under a bloody bandage. \"Leave a man to his misery, can't you?\"",
				"options": [{"text": "What happened to you?", "next": "story"}, {"text": "Farewell."}]},
			"story": {"text": "\"Ruffians, that's what. In the Chetwood, on the Archet road, in broad daylight. Took my strongbox and broke my head for good measure. Butterbur's money was in that box. Go and ask him, if you care so much.\"",
				"options": [{"text": "Farewell."}]},
			"info": {"text": "\"Barliman sent you? Good.\" He touches his bandage. \"Five of them, maybe six, a mile into the Chetwood. Their leader was a big scarred southerner. His men called him Ulbert. They went off east, away from the road. If I were looking, I'd try the old woodcutters' clearing on the east side of the wood. And watch out for the one with the bow.\"",
				"options": [{"text": "I'll find them.", "cond": {"quest": Q, "stage": "start"}, "effects": [{"quest": Q, "stage": "camp_known"}]},
					{"text": "What else is in the box?", "next": "box"},
					{"text": "Farewell."}]},
			"box": {"text": "\"Butterbur's money, and some of my own. The box has my mark burned into the lid, so you'll know it. Bring it back unopened and I'll owe you a drink every time you're in Bree.\"",
				"options": [{"text": "I'll find them.", "cond": {"quest": Q, "stage": "start"}, "effects": [{"quest": Q, "stage": "camp_known"}]}, {"text": "Farewell."}]},
			"done": {"text": "\"There's the hero! You got my box back, and every penny in it. Here, take this. My wife's cheese, the best in Archet. Don't argue.\"",
				"options": [{"text": "Thank you, Wat.", "cond": {"flag": "wat_cheese", "not": true}, "effects": [{"give": "cheese"}, {"setFlag": "wat_cheese"}]}, {"text": "Farewell."}]},
		}},
	"ulbert": {"id": "ulbert", "speaker": "Ulbert",
		"entries": [{"cond": {"any": [{"flag": "ulbert_spared"}, {"flag": "ulbert_bribed"}]}, "node": "after"}, {"cond": {"hasItem": "strongbox"}, "node": "caught"}, {"node": "first"}],
		"nodes": {
			"first": {"text": "The scarred man looks you over without getting up from the fire. His men drift closer, hands on their weapons. \"Well. Either you're lost, or that fat innkeeper has found someone with more courage than sense. Which is it?\"",
				"options": [{"text": "Butterbur sent me. I want Wat's strongbox.", "next": "demand"}, {"text": "Who are you working for?", "next": "who"}, {"text": "Just passing through.", "next": "passing"}]},
			"who": {"text": "\"Men who pay better than Bree does. Men in the South who want to know who comes up the Road from the Shire, and when, and where they sleep.\" He shrugs. \"Watching is easy money. The carter was a bonus.\"",
				"options": [{"text": "About that carter...", "next": "demand"}, {"text": "Farewell."}]},
			"passing": {"text": "\"Then pass. Quickly.\" Two of his men grin at you, unpleasantly.",
				"options": [{"text": "Actually, Butterbur sent me. I want the strongbox.", "next": "demand"}, {"text": "Farewell."}]},
			"demand": {"text": "\"Do you, now.\" He stands, slowly. He is bigger than he looked sitting down. \"And what's to stop me leaving you in a ditch, like the carter?\"",
				"options": [
					# A visible threshold, no dice: it works once you have cut down one of his men.
					{"text": "Me. You've seen what I did to your man. Try it. (One of his men is down)", "cond": {"flag": "ulbert_man_down"}, "next": "backs_down"},
					{"text": "I'll pay you fifteen pennies for it. (15 pennies)", "cond": {"minGold": 15}, "next": "paid", "effects": [{"gold": -15}, {"give": "strongbox"}, {"quest": "chetwood_thieves", "stage": "have_box"}, {"setFlag": "ulbert_spared"}, {"msg": "Ulbert's men gather their things and melt into the trees."}]},
					{"text": "What would it take for me to forget I ever found you?", "next": "bribe"},
					{"text": "Then we fight.", "effects": [{"setFlag": "ulbert_hostile"}, {"msg": "\"Kill them,\" Ulbert says calmly."}]},
					{"text": "Farewell."}]},
			"backs_down": {"onEnter": BOX_GIVEN,
				"text": "He weighs you for a long moment. Then he spits into the fire and kicks the box across the clearing to your feet. \"Not worth bleeding for. Pack up, lads. We've been paid for watching, not for fighting.\" His men grumble, but they obey.",
				"options": [{"text": "And the letter in your belt. Hand it over.", "next": "letter"}, {"text": "Farewell."}]},
			"letter": {"onEnter": [{"give": "ulbert_letter"}],
				"text": "\"That's none of your affair.\" You hold his gaze. At last he pulls a folded letter from his belt and flings it at you. \"Read it and choke. I'm done with this country anyway.\"",
				"options": [{"text": "Farewell."}]},
			"paid": {"text": "Ulbert bites one of the coins, then laughs. \"An honest buyer! There's a rarity. Take your box. We'll be gone by nightfall.\"",
				"options": [{"text": "Farewell."}]},
			"bribe": {"text": "A slow grin spreads across his face. \"Now you're talking sense. Ten pennies for your trouble, and you never saw us. Tell the innkeeper the box went into the river. We'll be gone from the wood by tomorrow.\"",
				"options": [{"text": "Agreed. (Betray Barliman)", "effects": [{"gold": 10}, {"setFlag": "ulbert_bribed"}, {"quest": Q, "complete": "sold_out"}, {"msg": "Ulbert's men pack up the camp, strongbox and all, and vanish among the trees."}]},
					{"text": "No. I've changed my mind.", "next": "demand"}]},
			"caught": {"text": "Ulbert's eyes fall on the strongbox under your arm, and his face darkens. \"That's mine, thief. You should have kept walking.\"",
				"options": [{"text": "Come and take it, then.", "effects": [{"setFlag": "ulbert_hostile"}, {"setFlag": "seen_stealing"}]}]},
			"after": {"text": "\"We're leaving, aren't we? Go away.\"",
				"options": [{"text": "Farewell."}]},
		}},
}

## What happens in the world: entering the camp, picking up the box, killing Ulbert or his men.
const TRIGGERS := [
	{"on": "enter", "key": "ulbert_camp", "cond": {"any": [{"quest": Q, "notStarted": true}, {"quest": Q, "stage": ["start", "camp_known"]}]},
		"effects": [{"quest": Q, "stage": "found_camp"}]},
	{"on": "pickup", "key": "strongbox", "cond": {"flag": "ulbert_dead", "not": true},
		"effects": [{"give": "strongbox"}, {"setFlag": "stole_strongbox"}, {"quest": Q, "stage": "have_box"}]},
	{"on": "pickup", "key": "strongbox", "cond": {"flag": "ulbert_dead"},
		"effects": [{"give": "strongbox"}, {"quest": Q, "stage": "have_box"}]},
	{"on": "seen", "key": "strongbox_thief", "cond": {"hasItem": "strongbox"}, "effects": [{"setFlag": "seen_stealing"}, {"setFlag": "ulbert_hostile"}]},
	{"on": "kill", "key": "ulbert_man", "effects": [{"setFlag": "ulbert_man_down"}, {"setFlag": "ulbert_hostile"}]},
	{"on": "kill", "key": "ulbert", "effects": [{"setFlag": "ulbert_dead"}, {"setFlag": "ulbert_hostile"}]},
]
