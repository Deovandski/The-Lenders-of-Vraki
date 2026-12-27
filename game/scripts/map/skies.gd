class_name Skies
extends RefCounted
## The seasons and the weather. Both are shared by every game of the series and
## come from the date alone, so nothing here is saved, and nothing in the rules
## reads it: they only change how the map looks.
##
## The steps are gathered with the world (tools/world.ts): the seasons from
## HusbandOutWorld (world/seasons/), and the weather with its light way to show
## it from Vraki Atlas (world/weather/). When they aren't there, the map stays
## in summer and there is no weather. How often it rains, how a sign looks and
## how long it stays are the Atlas's: change them there.

const NONE := {"from": "summer", "to": "summer", "part": 1.0}

static var _opened := false
static var _sky: RefCounted       # world/weather/light_weather.gd
static var _seasons: RefCounted   # world/seasons/seasons.gd
static var _greens := {}


static func _open() -> void:
	if _opened:
		return
	_opened = true
	var weather := _made("weather/weather", [_read("weather/weather")])
	if weather != null:
		_sky = _made("weather/light_weather", [_read("weather/light"), weather])
	_seasons = _made("seasons/seasons", [_read("seasons/seasons")])
	if _seasons != null:
		_greens = _read("seasons/greens")


static func _made(script: String, with: Array) -> RefCounted:
	var file := "res://world/%s.gd" % script
	if not ResourceLoader.exists(file) or with.any(func(v: Variant) -> bool: return v is Dictionary and v.is_empty()):
		return null
	return (load(file) as GDScript).callv("new", with)


static func _read(name: String) -> Dictionary:
	return Db.world(name) if FileAccess.file_exists("res://world/%s.json" % name) else {}


## The day the series counts by, for a day of the game.
static func date(day: int) -> int:
	return VrakiDate.first_year() * VrakiDate.YEAR + day


# ---------------------------------------------------------------- the weather

## The Atlas's light weather, or null: `chip()`, `nearness()`, `fall()`.
static func sky() -> RefCounted:
	_open()
	return _sky


## Tells it which day it is, and how many seconds one takes. True when the
## signs change.
static func look(day: int, seconds := 1.0) -> bool:
	_open()
	return _sky != null and _sky.look(date(day), seconds)


## {kind, temp, …} for a town, as its sign says it. Empty without weather.
static func of(town: String) -> Dictionary:
	var t := Vraki.town(town)
	if sky() == null or t.is_empty() or _sky.day < 0:
		return {}
	return _sky.of(town, str(t.zone), float(t.x), float(t.y))


# ---------------------------------------------------------------- the seasons

static func has_seasons() -> bool:
	_open()
	return _seasons != null


## {from, to, part}: the season, and how far the turn to the next one is.
static func season(day: int) -> Dictionary:
	_open()
	return NONE if _seasons == null else _seasons.look(date(day))


## The colour the map's greens have around a point in a season, and how much of
## the way a town's greens go to it (`wearOf()` in vraki-atlas's
## src/atlas/seasons.ts). The towns' pictures are drawn in summer.
static func green(which: String, at: Vector2) -> Color:
	_open()
	if which == "summer" or _greens.is_empty():
		return Color.TRANSPARENT
	var wide := int(_greens.wide)
	var cell := int(at.y / float(_greens.cell)) * wide + mini(wide - 1, int(at.x / float(_greens.cell)))
	var summer: Variant = _greens.of.summer[cell]
	var now: Variant = _greens.of[which][cell]
	if summer == null or now == null:
		return Color.TRANSPARENT
	var c := Vector3(now[0], now[1], now[2])
	return Color(c.x / 255.0, c.y / 255.0, c.z / 255.0, minf(1.0, c.distance_to(Vector3(summer[0], summer[1], summer[2])) / 25.0))
