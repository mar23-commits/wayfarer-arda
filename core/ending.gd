## The feast at the end of the tale (spec section 5): every finished quest's ending read back, and
## "What became of them": how the lands and people fared from the hero's choices. Pure rules.
class_name Ending
extends RefCounted

## [title, how it ended] for every finished quest, in the order they appear in the journal.
static func readings(state: QuestState) -> Array:
	var out: Array = []
	for j: Dictionary in state.journal():
		if bool(j.done):
			out.append([String(j.title), String(j.text)])
	return out

static func _out(state: QuestState, id: String) -> String:
	return String(state.quests.get(id, {}).get("outcome", ""))

## A line for each land and person the hero's choices touched; what is not known is left out.
static func what_became(state: QuestState) -> Array:
	var lines: Array = []
	var ch := _out(state, "chetwood_thieves")
	if ch != "":
		if ch.contains("spared") or state.flags.has("ulbert_spared"):
			lines.append("Ulbert's band never troubled the Archet Road again. Some said one of them came back years later, with a wife and a trade, and paid Wat back every penny.")
		else:
			lines.append("The Archet Road was quiet after Ulbert's band was broken, and Wat the carter grew old and fat on it.")
	var aw := _out(state, "archet_wolves")
	if aw != "":
		lines.append("At Archet they still bar their doors on winter nights, but the wolves never came so near again, and Nat Rushlight tells the story every Yule, a little bigger each time.")
	var ponies := _out(state, "ponies")
	if ponies != "":
		lines.append("Brannock's ponies grew old in the Pony's stable, and he never again left the latch to the tether-yard undone.")
	if _out(state, "marsh_lamps") != "":
		lines.append("Cobb Fenn kept his lamps lit on the Midgewater plank way to the end of his days, and travellers blessed him for it.")
	if state.check({"quest": "the_rising", "done": true}):
		lines.append("The Shire was set to rights in a year: the sheds pulled down, the Row dug out fresh, the Water running clean again past Hobbiton.")
	if state.check({"quest": "new_row", "done": true}):
		lines.append("Old Gamgee lived out his days at Number Three, Bagshot Row, and grew the best potatoes on the Hill, as he had always said he would.")
	if state.check({"quest": "sams_saplings", "done": true}):
		lines.append("The young trees along the Bywater lane grew tall and fair beyond anything in the Shire, and the silver tree in the Party Field was the wonder of the neighbourhood.")
	var wed := _out(state, "the_wedding")
	if wed == "gift":
		lines.append("Sam and Rose lived at Bag End with a houseful of children, and the copper kettle bought with a Bree-lander's purse sang on their hob for fifty years.")
	elif wed == "toast":
		lines.append("Sam and Rose lived at Bag End with a houseful of children, and the old folk of Hobbiton talked of the Bree-lander's toast in the Party Field for fifty years.")
	if state.check({"quest": "the_last_ship", "done": true}):
		lines.append("Frodo went over the Sea, and was not seen again in Middle-earth. Sam was Mayor of the Shire seven times, and in his old age he too went west, the last of the Ring-bearers.")
	lines.append_array(FellowsBook.what_became(state))
	lines.append("And the Bree-lander who held the Road went on walking it, and was welcome at every door from the Havens to Rivendell.")
	return lines
