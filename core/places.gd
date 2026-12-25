## The places the compass band knows in the test land (spec section 10: towns, inns, dangerous
## places...). A place shows faint until found (walked near), as in Skyrim, then bright; finding it
## writes "New place found: ..." under the compass. Pure data from core/world_layout.gd.
class_name Places
extends RefCounted

const FIND_WITHIN := 70.0       # metres: walking this near a place finds it
const SHOW_WITHIN := 1500.0     # places further than this are left off the band
## Every marker kind the compass band can draw (world/compass_band.gd has a picture for each).
const KINDS := ["town", "gate", "danger", "wood", "inn", "camp", "cave", "ruin", "hill", "marsh", "bridge", "road"]

## [{id, name, kind (a compass marker kind), pos: Vector2, found_within}]
static func all() -> Array:
	return [
		{"id": "bree", "name": "Bree", "kind": "town", "pos": WorldLayout.TOWN_CENTRE, "found_within": 260.0},
		{"id": "west_gate", "name": "the West-gate of Bree", "kind": "gate", "pos": WorldLayout.west_gate(), "found_within": 40.0},
		{"id": "wolf_den", "name": "the wolves' den", "kind": "danger", "pos": WorldLayout.wolf_den(), "found_within": 45.0},
		{"id": "archet", "name": "Archet", "kind": "town", "pos": VillagePlan.VILLAGES.archet.centre, "found_within": 110.0},
		{"id": "staddle", "name": "Staddle", "kind": "town", "pos": VillagePlan.VILLAGES.staddle.centre, "found_within": 100.0},
		{"id": "combe", "name": "Combe", "kind": "town", "pos": VillagePlan.VILLAGES.combe.centre, "found_within": 100.0},
		{"id": "greenway", "name": "the Greenway", "kind": "road", "pos": WorldLayout.GREENWAY[3], "found_within": 40.0},
		{"id": "barrow_downs", "name": "the Barrow-downs", "kind": "hill", "pos": WorldLayout.BARROWS[0], "found_within": 300.0},
		{"id": "south_downs", "name": "the South Downs", "kind": "hill", "pos": Vector2(1300.0, 1750.0), "found_within": 400.0},
		{"id": "trollshaws", "name": "the Trollshaws", "kind": "wood", "pos": Vector2(5900.0, 0.0), "found_within": 300.0},
		{"id": "chetwood", "name": "the Chetwood", "kind": "wood", "pos": WorldLayout.CHETWOOD_CENTRE, "found_within": 700.0},
		{"id": "forsaken_inn", "name": "the Forsaken Inn", "kind": "ruin", "pos": WorldLayout.FORSAKEN_INN, "found_within": 50.0},
		{"id": "midgewater", "name": "the Midgewater Marshes", "kind": "marsh", "pos": WorldLayout.MIDGEWATER, "found_within": 380.0},
		{"id": "weathertop", "name": "Weathertop", "kind": "hill", "pos": WorldLayout.WEATHERTOP, "found_within": 220.0},
		{"id": "weather_hills", "name": "the Weather Hills", "kind": "hill", "pos": WorldLayout.WEATHER_HILLS[2], "found_within": 400.0},
		{"id": "lone_lands", "name": "the Lone-lands", "kind": "wood", "pos": Vector2(4400.0, 0.0), "found_within": 600.0},
		{"id": "last_bridge", "name": "the Last Bridge", "kind": "bridge", "pos": WorldLayout.LAST_BRIDGE, "found_within": 70.0},
		{"id": "brandywine_bridge", "name": "the Brandywine Bridge", "kind": "bridge", "pos": WorldLayout.brandywine_bridge(), "found_within": 70.0},
		{"id": "buckland", "name": "Buckland", "kind": "town", "pos": WorldLayout.BRANDY_HALL, "found_within": 260.0},
		{"id": "bucklebury", "name": "Bucklebury", "kind": "town", "pos": ShirePlan.VILLAGES.bucklebury.centre, "found_within": 90.0},
		{"id": "high_hay", "name": "the High Hay", "kind": "wood", "pos": Vector2(WorldLayout.high_hay_x(640.0), 640.0), "found_within": 60.0},
		{"id": "old_forest", "name": "the Old Forest", "kind": "wood", "pos": WorldLayout.OLD_FOREST, "found_within": 320.0},
		{"id": "bonfire_glade", "name": "the Bonfire Glade", "kind": "wood", "pos": OldForest.glade(), "found_within": 30.0},
		{"id": "frogmorton", "name": "Frogmorton", "kind": "town", "pos": WorldLayout.FROGMORTON, "found_within": 120.0},
		{"id": "bywater", "name": "Bywater", "kind": "town", "pos": WorldLayout.BYWATER, "found_within": 120.0},
		{"id": "hobbiton", "name": "Hobbiton", "kind": "town", "pos": WorldLayout.HOBBITON, "found_within": 150.0},
		{"id": "green_hills", "name": "the Green Hill Country", "kind": "wood", "pos": WorldLayout.GREEN_HILLS, "found_within": 400.0},
		{"id": "michel_delving", "name": "Michel Delving", "kind": "town", "pos": WorldLayout.MICHEL_DELVING, "found_within": 150.0},
		{"id": "white_downs", "name": "the White Downs", "kind": "hill", "pos": WorldLayout.WHITE_DOWNS, "found_within": 400.0},
		{"id": "far_downs", "name": "the Far Downs", "kind": "hill", "pos": WorldLayout.FAR_DOWNS, "found_within": 450.0},
		{"id": "tower_hills", "name": "the Tower Hills", "kind": "hill", "pos": WorldLayout.ELF_TOWERS[1], "found_within": 400.0},
		{"id": "grey_havens", "name": "the Grey Havens", "kind": "town", "pos": WorldLayout.MITHLOND, "found_within": 220.0},
		{"id": "stock", "name": "Stock", "kind": "town", "pos": ShirePlan.VILLAGES.stock.centre, "found_within": 100.0},
		{"id": "bamfurlong", "name": "Bamfurlong", "kind": "town", "pos": ShirePlan.VILLAGES.bamfurlong.centre, "found_within": 70.0},
		{"id": "crickhollow", "name": "Crickhollow", "kind": "town", "pos": ShirePlan.VILLAGES.crickhollow.centre, "found_within": 50.0},
		{"id": "tuckborough", "name": "Tuckborough", "kind": "town", "pos": ShirePlan.VILLAGES.tuckborough.centre, "found_within": 130.0},
	] + WildPlaces.places()

## The ids newly found from position p, given those found already.
static func newly_found(p: Vector2, found: Dictionary) -> Array:
	var out: Array = []
	for pl: Dictionary in all():
		if not found.has(pl.id) and p.distance_to(pl.pos) < float(pl.found_within):
			out.append(pl.id)
	return out

## The day within its own year: the tale's days count on from 1 January 3018 without wrapping
## (366 is 1 January 3019), so every reading of the calendar goes through this.
static func in_year(day: int) -> int:
	return posmod(day - 1, 365) + 1

## Month and day for a day of the year (a plain calendar, no leap year): [day, "September"].
static func date(day_of_year: int) -> Array:
	day_of_year = in_year(day_of_year)
	var months := [["January", 31], ["February", 28], ["March", 31], ["April", 30], ["May", 31], ["June", 30],
		["July", 31], ["August", 31], ["September", 30], ["October", 31], ["November", 30], ["December", 31]]
	var d := clampi(day_of_year, 1, 365)
	for m in months:
		if d <= int(m[1]):
			return [d, m[0]]
		d -= int(m[1])
	return [31, "December"]

## The season for a day of the year (northern, by the old quarter days).
static func season(day_of_year: int) -> String:
	day_of_year = in_year(day_of_year)
	if day_of_year < 80 or day_of_year >= 355:
		return "winter"
	if day_of_year < 172:
		return "spring"
	if day_of_year < 266:
		return "summer"
	return "autumn"
