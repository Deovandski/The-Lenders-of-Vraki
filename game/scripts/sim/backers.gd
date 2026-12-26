class_name Backers
extends RefCounted
## Who can stand behind the house. The words, lanes, years and rulings come
## from data/backers.json (copied into world/ by tools/world.ts); what a bonus
## and a catch do in numbers is in data/backer_effects.json, by the same id.

const LANES := {"fair": [-15.0, 100.0], "neutral": [-70.0, 70.0], "shark": [-100.0, 35.0], "hidden": [-100.0, 100.0]}


static func all() -> Array:
	return Db.world("backers").get("backers", []).filter(func(b: Dictionary) -> bool: return b.ruling == "approved")


static func get_one(id: String) -> Dictionary:
	for b: Dictionary in all():
		if b.id == id:
			return b
	return {}


## A backer's name, in the game's language.
static func name_of(id: String) -> String:
	return Words.named(get_one(id).get("name", id))


static func effects(id: String) -> Dictionary:
	return Db.data("backer_effects").get("backers", {}).get(id, {})


## The years a backer is there, read from its words: "955 to 1085, back from
## 1200" is [[955, 1085], [1200, 9999]]. No words means always.
static func years(b: Dictionary) -> Array:
	var words := str(b.get("years", ""))
	if words == "":
		return [[0, 9999]]
	var out: Array = []
	var span := RegEx.create_from_string("(\\d+) to (\\d+|the end)")
	for m in span.search_all(words):
		out.append([int(m.get_string(1)), 9999 if m.get_string(2) == "the end" else int(m.get_string(2))])
	var back := RegEx.create_from_string("back from (\\d+)").search(words)
	if back != null:
		out.append([int(back.get_string(1)), 9999])
	return out


static func there(b: Dictionary, year: int) -> bool:
	var gap: Array = effects(b.id).get("not_between", [])
	if not gap.is_empty() and year >= int(gap[0]) and year < int(gap[1]):
		return false
	return years(b).any(func(y: Array) -> bool: return year >= int(y[0]) and year < int(y[1]))


## The same, in this game: a faction the house broke backs nobody, and one it
## kept going still does (Rivals).
static func stands(g: Dictionary, b: Dictionary, year: int) -> bool:
	match Rivals.fate(g, str(b.get("faction", ""))):
		"broken": return false
		"kept": return true
	return there(b, year)


## The lane in a year: the Wood People start fair and turn shark.
static func lane(b: Dictionary, year: int) -> String:
	if b.has("lane_later") and year >= int(b.get("later_from", 9999)):
		return str(b.lane_later).trim_prefix("then ")
	return str(b.lane)


## The bonus in a year: [name, words], in English.
static func bonus(b: Dictionary, year: int) -> Array:
	if b.get("later_bonus", "") != "" and year >= int(b.get("later_from", 9999)):
		return [str(b.later_bonus_name), str(b.later_bonus)]
	return [str(b.bonus_name), str(b.bonus)]


## Can it back this house at all? A rival that can also be joined has a bonus.
static func joinable(b: Dictionary) -> bool:
	return b.bonus != "" and not effects(b.id).is_empty()


static func fits(g: Dictionary, b: Dictionary, year: int) -> bool:
	var limits: Array = LANES.get(lane(b, year) if lane(b, year) != "rival" else "shark", LANES.hidden)
	return float(g.standing) >= limits[0] and float(g.standing) <= limits[1]


## Everyone who would back the next generation. A new game has the opening six.
static func offers(g: Dictionary, year: int, generation: int) -> Array:
	if generation <= 1:
		return all().filter(func(b: Dictionary) -> bool: return b.group == "opening")
	var here := all().filter(func(b: Dictionary) -> bool:
		return joinable(b) and stands(g, b, year) and generation >= int(effects(b.id).get("from_generation", 1)))
	var willing := here.filter(func(b: Dictionary) -> bool: return fits(g, b, year))
	return willing if not willing.is_empty() else here


## The rival lender of a year, or "": Fine Print, then Thirty Days.
static func rival(g: Dictionary, year: int) -> Dictionary:
	for b: Dictionary in all():
		if b.lane == "rival" and stands(g, b, year) and g.backer != b.id:
			return b
	return {}


## The backer's rules in a year: `later` replaces what it names.
static func rules(id: String, year: int) -> Dictionary:
	var e := effects(id)
	var later: Dictionary = e.get("later", {})
	if later.is_empty() or year < int(later.from):
		return e
	var out := e.duplicate()
	for key in ["mods", "near", "yearly", "no_rivals"]:
		out.erase(key)
	out.merge(later, true)
	return out


## Is a town in a set ("towns", "region", "zones", "coast", "villages")?
static func within(where: Dictionary, id: String) -> bool:
	var t := Vraki.town(id)
	return (id in where.get("towns", [])) or (where.has("region") and where.region in t.regions) or (t.zone in where.get("zones", [])) \
		or (where.get("coast", false) and t.coast) or (where.get("villages", false) and t.kind == "village")
