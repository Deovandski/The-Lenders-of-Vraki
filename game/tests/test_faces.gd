extends Check
## The faces: this game's own reader (scripts/sim/faces.gd) against the
## finished ones Vraki Atlas gives, pixel for pixel.


func _init() -> void:
	if not Faces.here():
		ok(FileAccess.file_exists("res://world/world.json"), "vraki-atlas has no people/faces.vpfc.gz yet, so nobody has a face")
		ok(Faces.look(People.of("sanbi"), 0, 1015).is_empty(), "and nothing breaks without them")
		done("FACES")
		return
	_as_the_atlas("res://world/faces-check.json")
	if FileAccess.file_exists("res://world/faces-check-citizens.json"):
		_as_the_atlas("res://world/faces-check-citizens.json")
		_dressed_for_work()
	_who_has_one()
	done("FACES")


static func _sum(bytes: PackedByteArray) -> int:
	var h := 2166136261
	for b in bytes:
		h = ((h ^ b) * 16777619) & 0xffffffff
	return h


func _as_the_atlas(file: String) -> void:
	var list: Array = JSON.parse_string(FileAccess.get_file_as_string(file))
	var looks: Array = []
	var pictures: Array = []
	var took := 0
	for one: Dictionary in list:
		var look: Dictionary = one.look
		if one.has("who"):
			var all := People.of(one.region)
			look = Faces.look(all, int(one.who), int(one.year), one.get("rank", ""), Adventurers.famous(one.region, int(one.who)).get("face", {}))
			for k: String in one.look:
				var same: bool = absf(float(look.get(k, -1)) - float(one.look[k])) < 1e-9 if k == "grey" else look.get(k) == one.look[k]
				if not same:
					looks.append([one.region, one.who, k, look.get(k), one.look[k]])
			if look.size() != one.look.size():
				looks.append([one.region, one.who, look.keys(), one.look.keys()])
		var began := Time.get_ticks_usec()
		var pixels := Faces.paint(look)
		took += Time.get_ticks_usec() - began
		if _sum(pixels) != int(one.sum):
			pictures.append([one.get("region", ""), one.get("who", one.get("id", ""))])
	ok(list.size() > 20 and looks.is_empty(), "%d people look as Vraki Atlas says %s" % [list.size(), looks.slice(0, 4)])
	ok(pictures.is_empty(), "and their pictures are the same, pixel for pixel %s" % [pictures.slice(0, 4)])
	print("  a face takes %.1f ms" % (took / 1000.0 / list.size()))


func _who_has_one() -> void:
	var wrong: Array = []
	for region: String in ["sanbi", "freeish", "tolerideme", "gandew"]:
		var all := People.of(region)
		for p in range(0, all.count, 97):
			if all.alive(p, 1015) and all.grown(p, 1015) and Faces.look(all, p, 1015).is_empty():
				wrong.append([region, p])
	ok(wrong.is_empty(), "everybody grown has a face %s" % [wrong.slice(0, 4)])


## A guard wears what the guards of their town wear, and a child has no tools.
func _dressed_for_work() -> void:
	var all := People.of("sanbi")
	var guards := 0
	var wrong: Array = []
	for p in all.living_in("sanbi", 1015):
		var look := Faces.look(all, p, 1015)
		if all.trade(p, 1015) in ["City guard", "City guard captain"]:
			guards += 1
			if look.get("work", "") != "guard-sanbi":
				wrong.append(p)
		elif not look.is_empty() and not all.grown(p, 1015) and (look.has("tool") or look.has("work") or look.has("beard")):
			wrong.append(p)
	ok(guards > 0 and wrong.is_empty(), "%d guards in Sanbi wear its armour, and children have no tools %s" % [guards, wrong.slice(0, 4)])
