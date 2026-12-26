class_name Faces
extends RefCounted
## The face of anybody among the people of Vraki, as pixel art of 48 x
## 48. Vraki Atlas draws the parts (its people/faces.vpfc.gz, which
## tools/world.ts brings along) and says how to pick them. This is its
## src/people/face.ts in GDScript, step by step, and test_faces.gd holds it
## against the finished faces the Atlas gives.
##
##   var look := Faces.look(People.of("sanbi"), p, year, "pearl")
##   var pixels := Faces.paint(look)      red, green and blue, by rows
##
## Nothing is by chance and nothing is saved: the same person has the same
## face in every game, and a family looks like one. The face on a screen is
## Face (scripts/ui/face.gd).

const FILE := "res://world/faces.vpfc.gz"
const ALL := 0xffffffff

static var _open := false
static var _file := {}               # rules, size, inks, order, parts
static var _px: PackedByteArray
static var _seeds := {}
static var _known := {}              # what somebody got from their parents


## Is the Atlas's file here? Without it nobody has a face, and the game goes on.
static func here() -> bool:
	if not _open:
		_open = true
		if FileAccess.file_exists(FILE):
			_read(FileAccess.get_file_as_bytes(FILE))
	return not _file.is_empty()


static func _read(packed: PackedByteArray) -> void:
	var data := packed.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
	if data.size() < 8 or data.slice(0, 4).get_string_from_ascii() != "VPFC":
		push_error("Not a file of faces")
		return
	var length := data.decode_u32(4)
	var head: Dictionary = JSON.parse_string(data.slice(8, 8 + length).get_string_from_utf8())
	if int(head.version) != 1:
		push_error("The faces are version %d, and this reader knows version 1" % int(head.version))
		return
	_file = head
	_px = data.slice(8 + length)


static func size() -> int:
	return int(_file.size)


# ---------------------------------------------------------------- which face

## A number from 0 up to 1, always the same for this person and this question.
## The Atlas counts in whole numbers of 32 bits.
static func roll(region: String, who: int, about: String) -> float:
	var word := region + "/" + about
	if not _seeds.has(word):
		var s := 2166136261
		for c in word.to_ascii_buffer():
			s = ((s ^ c) * 16777619) & ALL
		_seeds[word] = s
	var a := (int(_seeds[word]) + (who + 1) * 0x9e3779b1) & ALL
	var t := ((a ^ (a >> 15)) * (1 | a)) & ALL
	t = ((t + (((t ^ (t >> 7)) * (61 | t)) & ALL)) ^ t) & ALL
	return float((t ^ (t >> 14)) & ALL) / 4294967296.0


## One of [[what, how common], …].
static func _among(weights: Array, x: float) -> String:
	var sum := 0.0
	for w: Array in weights:
		sum += float(w[1])
	var left := x * sum
	for w: Array in weights:
		left -= float(w[1])
		if left < 0.0:
			return w[0]
	return weights[-1][0]


static func _sex(all: People, p: int) -> String:
	return "f" if all.woman(p) else "m"


## How people dress and look where somebody grew up.
static func _folk(all: People, p: int) -> Dictionary:
	return _file.rules.folks[_file.rules.homes.get(all.first_home(p), all.region)]


## 0 is the lightest. That of a parent, between both, or as people have it
## where they're from.
static func _skin(all: People, p: int) -> int:
	var key := "%s/%d/skin" % [all.region, p]
	if _known.has(key):
		return _known[key]
	var skins: Array = _folk(all, p).skins
	var own := int(_among(range(skins.size()).map(func(k: int) -> Array: return [str(k), skins[k]]), roll(all.region, p, "skin")))
	var blood := all.blood(p)
	var a := _skin(all, blood[0]) if blood[0] >= 0 else own
	var b := _skin(all, blood[1]) if blood[1] >= 0 else own
	var x := roll(all.region, p, "skin-from")
	var out := a if x < 0.38 else (b if x < 0.76 else ((a + b) / 2 if x < 0.94 else own))
	_known[key] = out
	return out


## What somebody of this race and sex can have.
static func _choices(all: People, p: int, about: String) -> Array:
	match about:
		"cut":
			return _file.rules.cuts
		"nose":
			return _file.rules.noses
	var race: Dictionary = _file.rules.races.get(all.race(p), {})
	if race.is_empty():
		return []
	return {"build": race.builds, "eye": race.eyes, "hair": race.hair[_sex(all, p)]}[about]


## From a parent, `share` of the time from each, when they can have it at all.
static func _gene(all: People, p: int, about: String, share: float) -> String:
	var key := "%s/%d/%s" % [all.region, p, about]
	if _known.has(key):
		return _known[key]
	var x := roll(all.region, p, about + "-from")
	var blood := all.blood(p)
	var parent: int = blood[0] if x < share else (blood[1] if x < share * 2.0 else -1)
	var list := _choices(all, p, about)
	var out := _gene(all, parent, about, share) if parent >= 0 else ""
	if not list.any(func(w: Array) -> bool: return w[0] == out):
		out = _among(list, roll(all.region, p, about)) if not list.is_empty() else ""
	_known[key] = out
	return out


## What somebody looks like in a year, or {} for a Sorefaries and whoever
## isn't alive. `rank` is theirs as an adventurer, or "" for everybody else,
## who is dressed for their trade.
static func look(all: People, p: int, year: int, rank := "", by := {}) -> Dictionary:
	if not here():
		return {}
	var r: Dictionary = _file.rules
	var kind: Dictionary = r.races.get(all.race(p), {})
	if kind.is_empty() or not all.alive(p, year):
		return {}
	if rank == "" and r.has("civil"):
		return _citizen(all, p, year).merged(by, true)
	if not all.grown(p, year):
		return {}
	var sex := _sex(all, p)
	var folk := _folk(all, p)
	var age := all.age(p, year)
	var from := float(r.ages[all.race(p)][0])
	var to := float(r.ages[all.race(p)][1])
	var stage := "young" if age < from else ("grown" if age < to else "old")
	var dice := func(about: String) -> float: return roll(all.region, p, about)
	var one := func(about: String, list: Array) -> Array: return list[int(dice.call(about) * list.size())]
	var gear: Dictionary = r.gear.get(rank, {})
	var main: Array = one.call("colours", folk.colours)
	var hat: Array = one.call("hat-colour", folk.hat_colours)
	var style := _among(r.styles[sex], dice.call("style"))
	if sex == "m" and dice.call("thinning") < float({"young": 0.0, "grown": 0.12, "old": 0.45}[stage]):
		style = _among(r.old_men, dice.call("old"))
	var out := {
		"head": "%s-%s" % [_gene(all, p, "build", 0.35), sex], "skin": r.skins[_skin(all, p)],
		"hair": r.hair[_gene(all, p, "hair", 0.42)], "eye": r.eyes[_gene(all, p, "eye", 0.42)],
		"style": style, "cut": _gene(all, p, "cut", 0.4), "nose": _gene(all, p, "nose", 0.4),
		"ears": kind.ears, "veins": kind.veins, "teeth": kind.teeth,
		"clothes": _among(folk.clothes, dice.call("clothes")), "main": main[0], "trim": main[1],
		"extras": [], "stage": stage, "mood": "usual",
		"grey": clampf((age - from) / (to - from) * (0.35 + 0.5 * float(dice.call("grey"))), 0.0, 0.75),
	}
	for t in all.traits(p):
		out.mood = r.moods.get(t, out.mood)
	if sex == "m":
		var beard := _among(r.beards, dice.call("beard"))
		if beard != "none":
			out.beard = beard
	if not style in r.no_hat:
		if not gear.is_empty() and dice.call("helmet") < float(gear.helmet):
			out.hat = "helmet"
		elif dice.call("hat") < float(folk.hat):
			out.merge({"hat": _among(folk.hats, dice.call("which-hat")), "hat_colour": hat[0], "band": hat[1]})
	var has := func(what: String, chance: float) -> void:
		if dice.call(what) < chance:
			out.extras.append(what)
	if _skin(all, p) < 3:
		has.call("freckles", float(r.extras.freckles))
	has.call("earrings", float(r.extras.earrings_f if sex == "f" else r.extras.earrings_m))
	has.call("paint", float(folk.get("paint", 0.0)))
	if not gear.is_empty():
		has.call("scar", float(gear.scar))
		has.call("nose-scar", float(gear.scar) / 2.0)
		has.call("patch", float(gear.patch))
		out.gear = rank
	if not "patch" in out.extras:
		has.call("glasses", float(r.extras.glasses_old if stage == "old" else r.extras.glasses))
	out.merge(by, true)
	return out


## What somebody's trade in a year changes about them, by its id in the
## Atlas's rules, or "". A guard dresses as the guards do where they live.
static func job(all: People, p: int, year: int) -> String:
	var id := str(_file.rules.trades.get(all.trade(p, year), ""))
	return id.replace("*", _file.rules.homes.get(all.home_id(p, year), all.region)) if "*" in id else id


## Everybody but the adventurers: a child, or somebody dressed for their trade.
static func _citizen(all: People, p: int, year: int) -> Dictionary:
	var r: Dictionary = _file.rules
	var c: Dictionary = r.civil
	var kind: Dictionary = r.races[all.race(p)]
	var sex := _sex(all, p)
	var folk := _folk(all, p)
	var work: Dictionary = r.jobs.get(job(all, p, year), {})
	var age := all.age(p, year)
	var grown := all.grown(p, year)
	var small := age < all.grown_at(p) * float(c.child)
	var from := float(r.ages[all.race(p)][0])
	var to := float(r.ages[all.race(p)][1])
	var stage := "young" if age < from else ("grown" if age < to else "old")
	var dice := func(about: String) -> float: return roll(all.region, p, about)
	var one := func(about: String, list: Array) -> Variant: return list[int(dice.call(about) * list.size())]
	var main: Array = one.call("colours", work.get("colours", folk.colours))
	var style := _among(r.styles[sex], dice.call("style"))
	if dice.call("civil-style") < float(c.style):
		style = _among(c.styles[sex], dice.call("which-civil-style"))
	if not grown and style == "bald":
		style = "short"
	if sex == "m" and dice.call("thinning") < float({"young": 0.0, "grown": 0.12, "old": 0.45}[stage]):
		style = _among(r.old_men, dice.call("old"))
	var out := {
		"head": "%s-%s" % ["child" if small else _gene(all, p, "build", 0.35), sex], "skin": r.skins[_skin(all, p)],
		"hair": r.hair[_gene(all, p, "hair", 0.42)], "eye": r.eyes[_gene(all, p, "eye", 0.42)],
		"style": style, "cut": _gene(all, p, "cut", 0.4), "nose": _gene(all, p, "nose", 0.4),
		"ears": kind.ears, "veins": kind.veins, "teeth": kind.teeth,
		"clothes": _among(work.get("clothes", folk.clothes), dice.call("clothes")), "main": main[0], "trim": main[1],
		"extras": [], "stage": stage, "mood": "usual", "ground": one.call("ground", c.grounds),
		"grey": clampf((age - from) / (to - from) * (0.35 + 0.5 * float(dice.call("grey"))), 0.0, 0.75),
	}
	for t in all.traits(p):
		out.mood = r.moods.get(t, out.mood)
	if sex == "m" and grown:
		var beard := _among(c.beards, dice.call("which-civil-beard")) if dice.call("civil-beard") < float(c.beard) else _among(r.beards, dice.call("beard"))
		if beard != "none":
			out.beard = beard
	var hats: Array = work.get("hats", folk.hats)
	if dice.call("hat") < float(work.get("hat", float(folk.hat) * (1.0 if grown else 0.5))):
		# Under its own helmet a guard's hair is flat.
		if work.has("hats") and str(hats[0][0]).begins_with("guard-") and style in r.no_hat:
			out.style = "short"
		if not out.style in r.no_hat:
			var hat := _among(hats, dice.call("which-hat"))
			var colors: Array = one.call("hat-colour", work.get("hat_colours", folk.hat_colours))
			out.merge({"hat": "cap" if small and hat == "feather" else hat, "hat_colour": colors[0], "band": colors[1]})
	for what: String in ["work", "tool"]:
		var has_it := _among(work[what], dice.call(what)) if work.has(what) else "none"
		if has_it != "none":
			out[what] = has_it
	if work.has("strap"):
		out.strap = one.call("strap", work.strap)
	if work.has("steel"):
		out.steel = work.steel
	var has := func(what: String, chance: float) -> void:
		if dice.call(what) < chance and not what in out.extras:
			out.extras.append(what)
	if _skin(all, p) < 3:
		has.call("freckles", float(r.extras.freckles) * (2.0 if small else 1.0))
	has.call("mole", float(c.extras.mole))
	if sex == "f" and not out.has("hat"):
		has.call("flower", float(c.extras.flower))
	if not grown:
		return out
	var more: Dictionary = work.get("extras", {})
	has.call("earrings", float(r.extras.earrings_f if sex == "f" else r.extras.earrings_m))
	has.call("paint", float(folk.get("paint", 0.0)))
	for what: String in more:
		if what != "pipe":
			has.call(what, float(more[what]))
	if not "monocle" in out.extras:
		has.call("glasses", float(r.extras.glasses_old if stage == "old" else r.extras.glasses))
	if not "stalk" in out.extras:
		has.call("pipe", float(more.get("pipe", 0.0)) + (float(c.extras.pipe) if sex == "m" and stage == "old" else 0.0))
	return out


# ---------------------------------------------------------------- the picture

## The parts of a look, from back to front. One a head doesn't have is left out.
static func layers(l: Dictionary) -> Array[String]:
	var pick := {
		"backdrop": ["backdrop"], "hair-back": ["hair-back/" + l.style], "body": ["body/" + l.clothes],
		"veins": ["veins"] if l.get("veins", false) else [], "teeth": ["teeth"] if l.get("teeth", false) else [],
		"ears": ["ears/" + l.ears], "head": ["head"], "nose": ["nose/" + l.nose], "age": ["age/" + l.stage],
		"eyes": ["eyes/%s/%s" % [l.cut, l.mood]], "mouth": ["mouth/" + l.mood],
		"extra": (l.extras as Array).map(func(e: String) -> String: return "extra/" + e),
		"hair": ["hair/" + l.style], "hair-over": ["hair-over/" + l.style],
		"hat-back": ["hat-back/" + l.hat] if l.has("hat") else [], "hat": ["hat/" + l.hat] if l.has("hat") else [],
		"tool": ["tool/" + l.tool] if l.has("tool") else [], "work": ["work/" + l.work] if l.has("work") else [],
		"gear": ["gear/" + l.gear] if l.has("gear") else [], "beard": ["beard/" + l.beard] if l.has("beard") else [],
	}
	var out: Array[String] = []
	for o: String in _file.order:
		for n: String in pick.get(o, []):
			if _file.parts.has(l.head + "/" + n):
				out.append(l.head + "/" + n)
	return out


static func _rgb(c: String) -> Array[float]:
	var n := c.hex_to_int()
	return [float(n >> 16), float(n >> 8 & 255), float(n & 255)]


static func _mixed(a: Array[float], b: Array[float], t: float) -> Array[float]:
	return [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t]


## Every ink in the colours of a look, three bytes each. The first is empty.
static func _paints(l: Dictionary) -> PackedByteArray:
	var gear: Dictionary = _file.rules.gear.get(l.get("gear", ""), {})
	var hair := _mixed(_rgb(l.hair), _rgb(_file.rules.grey), float(l.grey))
	var roles := {
		"skin": _mixed(_rgb(l.skin), _rgb("cdb7a8"), 0.16) if l.stage == "old" else _rgb(l.skin),
		"hair": hair, "tips": _rgb(l.tips) if l.has("tips") else hair, "eye": _rgb(l.eye), "main": _rgb(l.main), "trim": _rgb(l.trim),
		"hat": _rgb(l.get("hat_colour", l.main)), "band": _rgb(l.get("band", l.trim)),
		"strap": _rgb(l.get("strap", gear.get("strap", "7a5a3c"))), "steel": _rgb(l.get("steel", gear.get("steel", "9a97a6"))),
		"gem": _rgb(l.get("gem", gear.get("gem", "e8bd4e"))), "ground": _rgb(l.get("ground", gear.get("gem", l.main))),
	}
	var out := PackedByteArray()
	out.resize((_file.inks as Array).size() * 3)
	for n in range(1, (_file.inks as Array).size()):
		var steps: PackedStringArray = str(_file.inks[n]).split(">")
		var c: Array[float] = roles[steps[0]] if roles.has(steps[0]) else _rgb(steps[0])
		for k in range(1, steps.size()):
			var to := steps[k].split("*")
			c = _mixed(c, _rgb(to[0]), to[1].to_float())
		for k in 3:
			out[n * 3 + k] = int(floorf(c[k] + 0.5))
	return out


## The face, three bytes a pixel.
static func paint(l: Dictionary) -> PackedByteArray:
	var wide := size()
	var colors := _paints(l)
	var out := PackedByteArray()
	out.resize(wide * wide * 3)
	for name_ in layers(l):
		var part: Array = _file.parts[name_]
		var w := int(part[2])
		var from := int(part[4])
		for y in int(part[3]):
			var o := ((int(part[1]) + y) * wide + int(part[0])) * 3
			for x in w:
				var ink := _px[from + y * w + x] * 3
				if ink > 0:
					out[o] = colors[ink]
					out[o + 1] = colors[ink + 1]
					out[o + 2] = colors[ink + 2]
				o += 3
	return out
