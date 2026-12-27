extends Check
## The seasons and the weather: this game's copies of the shared steps against
## the days the other repositories worked out, and what the map asks of them.


func _init() -> void:
	_seasons()
	_weather()
	_signs()
	done("SKIES")


func _seasons() -> void:
	if not Skies.has_seasons():
		ok(Skies.season(100) == Skies.NONE and Skies.green("fall", Vector2(1700, 900)).a == 0.0, "without the seasons it's always summer")
		return
	var wrong: Array = Db.world("seasons/examples").look.filter(func(e: Array) -> bool:
		var l: Dictionary = Skies._seasons.look(e[0])
		return l.from != e[1] or l.to != e[2] or absf(l.part - e[3]) > 0.001)
	ok(wrong.is_empty(), "every season is the Atlas's %s" % [wrong.slice(0, 3)])
	var seen := {}
	for day in VrakiDate.YEAR:
		seen[Skies.season(day).to] = true
	ok(seen.size() == 4, "a year has four of them")
	ok(Skies.season(10) == Skies.season(10 + 300 * VrakiDate.YEAR), "and three hundred years on they're the same")
	var at := Vector2(1700, 900)
	ok(Skies.green("summer", at).a == 0.0, "the towns' greens stay as they're drawn in summer")
	var changed := 0
	for t: Dictionary in Vraki.towns().values():
		if Skies.green("winter", Vector2(t.x, t.y)).a > 0.0:
			changed += 1
	ok(changed > 30, "and change with the map in winter (%d towns)" % changed)


func _weather() -> void:
	if Skies.sky() == null:
		ok(Skies.of("sanbi").is_empty() and not Skies.look(5), "without the weather there are no signs")
		return
	var w: RefCounted = Skies.sky()._weather
	var wrong: Array = Db.world("weather/examples").examples.filter(func(e: Array) -> bool:
		var is_: Dictionary = w.at(int(e[0]), int(e[1]), e[2], e[3], w.climate(e[4]))
		return is_.kind != e[5] or absf(is_.temp - e[6]) > 0.006)
	ok(wrong.is_empty(), "every day's weather is the Atlas's %s" % [wrong.slice(0, 3)])
	var off: Array = Skies.sky().rules.examples.filter(func(e: Array) -> bool:
		return Skies.sky().span(e[1]) != int(e[2]) or Skies.sky().shown(e[0], e[1]) != int(e[3]))
	ok(off.is_empty(), "and a sign stays as long as it says %s" % [off])
	Skies.look(0)
	var turns := 0
	for day in range(1, 101):
		turns += int(Skies.look(day))
	ok(turns == 20, "at a second a day the signs change every five days (%d times in a hundred)" % turns)
	var kinds := {}
	var snow := {}
	var began := Time.get_ticks_usec()
	for day in range(0, VrakiDate.YEAR * 2, 5):
		Skies.look(day)
		for t: Dictionary in Vraki.towns().values():
			var now := Skies.of(t.id)
			kinds[now.kind] = true
			if now.kind == "snow":
				snow[t.id] = true
	print("  every town once: %.1f ms" % [(Time.get_ticks_usec() - began) / 1000.0 / 146.0])
	ok(kinds.size() == 6, "every kind of weather comes by %s" % [kinds.keys()])
	ok(not snow.is_empty() and not snow.has("endlessfog") and not snow.has("endlessboil"), "it snows in %d towns, and never in Endlessfog" % snow.size())


func _signs() -> void:
	if Skies.sky() == null:
		return
	var chips: Dictionary = Db.data("chips").chips
	var bare: Array = Skies.sky().rules.signs.keys().filter(func(k: String) -> bool: return not chips.has("weather-" + k))
	ok(bare.is_empty(), "every kind of weather has its chip %s" % [bare])
