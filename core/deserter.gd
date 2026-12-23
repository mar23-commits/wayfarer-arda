## The Man Who Wants Out (spring and summer 3019, Bywater): a young Man of the Chief's, half-starved
## and far from home, behind the Green Dragon at dusk, asking the hero to help him slip away south.
## Help him go, hand him to the Tooks, keep him on as eyes inside, or leave him; it shows at the
## Battle of Bywater. Pure rules, no nodes.
class_name Deserter
extends RefCounted

const QUEST := "deserter"
const NEAR := 9.0

## Out behind the Green Dragon at dusk, from the sowing until the harvest is in.
static func about(beat: int, hour: float) -> bool:
	return beat >= Tale.SOWING and beat < Tale.HARVEST and (hour >= 19.0 or hour < 1.0)

## Where he waits: round the back of the inn, out of the light.
static func spot(hm: HeightMap) -> Vector2:
	var inn: Dictionary = ShirePlan.green_dragon(hm)
	return ShirePlan.before_house(inn, -((inn.size as Vector2).y + 3.0), 2.0)

## What the battle's end says of him, by what the hero did.
static func battle_line(state: QuestState) -> String:
	match String(state.quests.get(QUEST, {}).get("outcome", "")):
		"eyes":
			return " Afterwards Farmer Cotton tells you that the young Man from behind the Green Dragon came to his door in the night before, white as milk, with the hour the Men would march and how many; and that he is sitting in the Cottons' kitchen now with a blanket round him, and nobody is to touch him."
		"stayed":
			return " Among the Men who throw down their weapons in the lane you see the young one from behind the Green Dragon, sitting in the ditch with his hands on his head, not looking at anybody."
		"tooks":
			return " In Tuckborough, they say, the Tooks have let their prisoner go now it is over, with a loaf and a blanket and the road south."
	return ""
