class_name People
extends RefCounted
## The people of Vraki: who lives where from 680 to 1390 A.G., with names,
## trades, homes and families. Vraki Atlas makes them, one file per region,
## and tools/world.ts brings the files along as they are. How to read one is
## in vraki-atlas's people/README.md, and this grew out of its read.gd.
##
##   var all := People.of("sanbi")            null while a browser fetches it
##   for i in all.living_in("triangle", 1015):
##       print(all.badge(i, 1015), ", ", all.trade(i, 1015))
##
## A person is a number, and it never changes: a save can keep it. Nothing
## here knows about loans. Who borrows is scripts/sim/borrowers.gd.

const FILE := "res://world/people/%s.vppl.gz"
const RACES := ["human", "darfaries", "wozefaries", "sorefaries"]

static var _regions := {}
## Regions somebody asked for whose file isn't in the game: a browser fetches
## them (scripts/autoload/people_files.gd).
static var wanted := {}

var region := ""
var tables: Dictionary
var count := 0

var _data: PackedByteArray
var _at := {}
var _from := {}           # "homes" -> where each person's steps begin
var _mother: PackedInt32Array
var _father: PackedInt32Array
var _kids_from: PackedInt32Array
var _kids: PackedInt32Array
var _town_of: PackedInt32Array   # a home -> a number in _towns, -1 is elsewhere
var _towns: Array[String] = []
var _lived: Array[PackedInt32Array] = []   # everybody who ever lived in a town, by birth


## The people of a region, or null when their file isn't here (yet).
static func of(region_: String) -> People:
	if _regions.has(region_):
		return _regions[region_]
	if FileAccess.file_exists(FILE % region_):
		return take(region_, FileAccess.get_file_as_bytes(FILE % region_))
	if region_ != "":
		wanted[region_] = true
	return null


## Opens the bytes of a region's file. null when it's something else.
static func take(region_: String, packed: PackedByteArray) -> People:
	var p := People.new()
	if not p._open(packed):
		push_error("Not a file of people: " + region_)
		return null
	p.region = region_
	_regions[region_] = p
	wanted.erase(region_)
	return p


## Which region's file has the people of a town. Forway's are in all four, and
## the game takes those of the region it counts Forway to.
static func region_of(town: String) -> String:
	return str(Vraki.town(town).get("region", ""))


func _open(packed: PackedByteArray) -> bool:
	_data = packed.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP) if packed.size() > 2 else PackedByteArray()
	if _data.size() < 8 or _data.slice(0, 4).get_string_from_ascii() != "VPPL":
		return false
	var length := _data.decode_u32(4)
	var head: Variant = JSON.parse_string(_data.slice(8, 8 + length).get_string_from_utf8())
	if typeof(head) != TYPE_DICTIONARY or int(head.version) != 1:
		return false
	tables = head
	count = int(tables.people)
	var o := 8 + length
	for c: Dictionary in tables.columns:
		_at[c.name] = o
		o += int(c.count) * int({"u8": 1, "u16": 2, "i32": 4}[c.width])
	for s: String in ["names", "guilds", "homes", "trades", "partners"]:
		var from := PackedInt32Array()
		from.resize(count + 1)
		var base: int = _at[s + ".count"]
		var sum := 0
		for i in count:
			from[i] = sum
			sum += _data[base + i]
		from[count] = sum
		_from[s] = from
	_families()
	_places()
	return true


## Mothers and fathers as numbers, and the children worked out from them.
func _families() -> void:
	_mother = _data.slice(_at.mother, _at.mother + count * 4).to_int32_array()
	_father = _data.slice(_at.father, _at.father + count * 4).to_int32_array()
	_kids_from.resize(count + 1)
	for i in count:
		var m := _mother[i]
		var f := _father[i]
		_mother[i] = i - m if m != 0 else -1
		_father[i] = i - f if f != 0 else -1
		if m != 0:
			_kids_from[i - m] += 1
		if f != 0:
			_kids_from[i - f] += 1
	var sum := 0
	for i in count + 1:
		var n := _kids_from[i]
		_kids_from[i] = sum
		sum += n
	_kids.resize(sum)
	var next := _kids_from.duplicate()
	for i in count:
		for parent: int in [_mother[i], _father[i]]:
			if parent >= 0:
				_kids[next[parent]] = i
				next[parent] += 1


## Which town each home is in: villages that share a point on the map belong to
## its town, such as Big Gyut to Freeish.
func _places() -> void:
	for p: Dictionary in tables.places:
		var town := str(p.get("in", p.id))
		if not town in _towns:
			_towns.append(town)
			_lived.append(PackedInt32Array())
		_town_of.append(_towns.find(town))
	for e in tables.elsewhere:
		_town_of.append(-1)
	var from: PackedInt32Array = _from.homes
	var base: int = _at["homes.value"]
	for i in count:
		var last := -1
		for k in range(from[i], from[i + 1]):
			var t := _town_of[_data.decode_u16(base + k * 2) - 1]
			if t >= 0 and t != last:
				_lived[t].append(i)
			last = t


# ---------------------------------------------------------------- one person

func born(i: int) -> int:
	return _data.decode_u16(_at.born + i * 2) + int(tables.first)


## They are alive up to this year, but not in it.
func died(i: int) -> int:
	return born(i) + _data.decode_u16(_at.years + i * 2)


func alive(i: int, year: int) -> bool:
	return born(i) <= year and year < died(i)


func age(i: int, year: int) -> int:
	return year - born(i)


func woman(i: int) -> bool:
	return _data[_at.kind + i] & 1 == 1


func race(i: int) -> String:
	return RACES[_data[_at.kind + i] >> 1]


## Old enough to work, marry and borrow: never before 18, and never a
## Sorefaries.
func grown(i: int, year: int) -> bool:
	return grown_at(i) > 0 and year >= born(i) + grown_at(i)


## The age they're grown at, and 0 for a Sorefaries.
func grown_at(i: int) -> int:
	var from: Variant = tables.grown[_data[_at.kind + i] >> 1]
	return int(from) if from != null else 0


## What "names", "guilds", "homes" or "trades" was in a year, as a number in
## its list, and for "partners" the person. -1 when nothing yet.
func _step(i: int, what: String, year: int) -> int:
	var from: PackedInt32Array = _from[what]
	var years: int = _at[what + ".year"]
	var y := year - int(tables.first)
	var k := from[i + 1] - 1
	while k >= from[i] and _data.decode_u16(years + k * 2) > y:
		k -= 1
	return -1 if k < from[i] else _value(i, what, k)


func _value(i: int, what: String, k: int) -> int:
	if what == "partners":
		var back := _data.decode_s32(_at["partners.value"] + k * 4)
		return -1 if back == 0 else i - back
	return _data.decode_u16(_at[what + ".value"] + k * 2) - 1


## The first name.
func called(i: int, year: int) -> String:
	var n := _step(i, "names", maxi(year, born(i)))
	return str(tables.names[n]) if n >= 0 else ""


## NAME PLACE GUILD, as on a badge (Lore). Not everybody has a guild.
func badge(i: int, year: int) -> String:
	var y := clampi(year, born(i), died(i) - 1)
	var words: Array[String] = [called(i, y)]
	var home := _step(i, "homes", y)
	if home >= 0 and home < tables.places.size():
		words.append(str(tables.places[home].badge))
	var guild := _step(i, "guilds", y)
	if guild >= 0:
		words.append(str(tables.guilds[guild]))
	return " ".join(words)


## In English, to be shown with Words.of(). "" for a child.
func trade(i: int, year: int) -> String:
	var t := _step(i, "trades", mini(year, died(i) - 1))
	return str(tables.trades[t].name) if t >= 0 else ""


## Since when they've had one of some trades, without a break, up to a year.
func trade_since(i: int, year: int, among: Array) -> int:
	var from: PackedInt32Array = _from.trades
	var out := year
	for k in range(from[i], from[i + 1]):
		var y := _data.decode_u16(_at["trades.year"] + k * 2) + int(tables.first)
		if y > year:
			break
		if not str(tables.trades[_value(i, "trades", k)].name) in among:
			out = year
		elif out == year:
			out = y
	return out


## The trades they still take up after a year: [[year, trade], …].
func trades_after(i: int, year: int) -> Array:
	var out: Array = []
	var from: PackedInt32Array = _from.trades
	for k in range(from[i], from[i + 1]):
		var y := _data.decode_u16(_at["trades.year"] + k * 2) + int(tables.first)
		if y > year:
			out.append([y, str(tables.trades[_value(i, "trades", k)].name)])
	return out


## The town they live in, by its id on the map, or "" when it's in another
## region.
func town(i: int, year: int) -> String:
	var home := _step(i, "homes", clampi(year, born(i), died(i) - 1))
	return _towns[_town_of[home]] if home >= 0 and _town_of[home] >= 0 else ""


## The name of the place they live in: a village of Freeish, or a region.
func home_name(i: int, year: int) -> String:
	var home := _step(i, "homes", clampi(year, born(i), died(i) - 1))
	if home < 0:
		return ""
	var here: int = tables.places.size()
	return str(tables.places[home].name) if home < here else str(tables.elsewhere[home - here])


## Two traits, in English.
func traits(i: int) -> Array[String]:
	return [str(tables.traits[_data[_at.trait1 + i]]), str(tables.traits[_data[_at.trait2 + i]])]


## "" when they have none, and for everybody who isn't grown.
func vice(i: int, year: int) -> String:
	var v := _data[_at.vice + i] - 1
	return str(tables.vices[v]) if v >= 0 and grown(i, year) else ""


## The first year after `year` in which they no longer live in the same town:
## they moved, or died.
func leaves(i: int, year: int) -> int:
	var here := town(i, year)
	var from: PackedInt32Array = _from.homes
	for k in range(from[i], from[i + 1]):
		var y := _data.decode_u16(_at["homes.year"] + k * 2) + int(tables.first)
		if y > year and town(i, y) != here:
			return y
	return died(i)


# ---------------------------------------------------------------- families

## A baby thrown off Gandew's Goodbye Cliff grows up in Flatland, and nobody
## around it knows whose it is. The Atlas does, but no screen may tell.
func thrown(i: int) -> bool:
	return _mother[i] >= 0 and _step(_mother[i], "homes", born(i)) != _step(i, "homes", born(i))


## The real mother and father, for what somebody looks like (Faces). A screen
## that names parents asks parents(), which keeps the secret.
func blood(i: int) -> Array[int]:
	return [_mother[i], _father[i]]


## Where somebody was born: the place's id, or the name of another region.
func first_home(i: int) -> String:
	return _home_id(_value(i, "homes", int(_from.homes[i])))


## The same for where they live in a year.
func home_id(i: int, year: int) -> String:
	return _home_id(_step(i, "homes", clampi(year, born(i), died(i) - 1)))


func _home_id(home: int) -> String:
	var here: int = tables.places.size()
	return str(tables.places[home].id) if home < here else str(tables.elsewhere[home - here])


## The mother and the father, as far as people know.
func parents(i: int) -> Array[int]:
	var out: Array[int] = []
	if not thrown(i):
		for p: int in [_mother[i], _father[i]]:
			if p >= 0:
				out.append(p)
	return out


## Every child they ever have, the oldest first.
func kids(i: int) -> Array[int]:
	var out: Array[int] = []
	for k in range(_kids_from[i], _kids_from[i + 1]):
		if not thrown(_kids[k]):
			out.append(_kids[k])
	return out


## The one they last settled down with. -1 when nobody yet.
func partner(i: int, year: int) -> int:
	return _step(i, "partners", year)


## Brothers and sisters, half ones too.
func siblings(i: int) -> Array[int]:
	var out: Array[int] = []
	for p in parents(i):
		for k in kids(p):
			if k != i and not k in out:
				out.append(k)
	return out


# ---------------------------------------------------------------- a town

## Every town of the region that has people, by its id on the map.
func towns() -> Array[String]:
	return _towns.duplicate()


## Everybody who may live in a town in a year: the ones born in a time that
## fits, still to be looked at one by one. In order of birth.
func about(town_: String, year: int) -> PackedInt32Array:
	var n := _towns.find(town_)
	if n < 0:
		return PackedInt32Array()
	var all := _lived[n]
	return all.slice(_first_born(all, year - 350), _first_born(all, year + 1))


## Where in a list the people born in a year or later begin.
func _first_born(list: PackedInt32Array, year: int) -> int:
	var low := 0
	var high := list.size()
	while low < high:
		var middle := (low + high) / 2
		if born(list[middle]) < year:
			low = middle + 1
		else:
			high = middle
	return low


func living_in(town_: String, year: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var last := -1
	for i in about(town_, year):
		if i != last and alive(i, year) and town(i, year) == town_:
			out.append(i)
		last = i
	return out
