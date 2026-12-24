class_name HouseSheet
extends Sheet
## The family: who runs it, who stands behind it, what it's known for, and the
## steward.

signal open_medals


func shape() -> Variant:
	var g := Game.g
	return [g.generation, g.backer, g.steward.on, g.steward.leaning, (g.steward.report as Array).size(), VrakiDate.year(int(g.day)), g.get("angry", false)]


func build() -> void:
	var g := Game.g
	var year := VrakiDate.year(int(g.day))
	add_child(Ui.title(g.name, 24))
	var last: bool = int(g.generation) * int(VrakiDate.config().generation_years) + VrakiDate.first_year() >= int(VrakiDate.config().end_year)
	add_child(said(func() -> String:
		var every := int(VrakiDate.config().generation_years) * VrakiDate.YEAR
		var left := every - int(Game.g.day) % every
		return "%s generation. %s in %s (%s)." % [VrakiDate.ordinal(int(Game.g.generation)), "The end of the story" if last else "The heir takes over", VrakiDate.span(left), VrakiDate.real_time(left)], 13, Ui.DIM, "text", true))
	add_child(BackerCard.make(Backers.get_one(g.backer), year, "Behind the house", g.get("angry", false)))
	_name()
	_steward()
	_traditions()
	var facts := [
		["Earned since the first book", Balls.words(float(g.lifetime))],
		["Offices", str(g.towns.size())],
		["Towns doing well", str(House.thriving(g))],
		["Loans paid back", Balls.number(g.stats.get("loans_paid", 0))],
		["Loans forgiven", Balls.number(g.stats.get("forgiven", 0))],
		["Shops taken", Balls.number(g.stats.get("seized", 0))],
	]
	add_child(Ui.card(facts.map(func(f: Array) -> Control: return Ui.row([Ui.text(f[0], 14, Ui.DIM), Ui.label(f[1], 14, Ui.INK_LIGHT, "bold")]))))
	add_child(Ui.button("Achievements: %d of %d" % [Saves.medals().size(), Achievements.all().size()], func() -> void: open_medals.emit()))


## Shark on the left, fair on the right.
func _name() -> void:
	var line := Control.new()
	line.custom_minimum_size.y = 22
	line.draw.connect(func() -> void:
		var w := line.size.x
		var y := 11.0
		line.draw_line(Vector2(4, y), Vector2(w * 0.35, y), Ui.SHARK, 6.0)
		line.draw_line(Vector2(w * 0.35, y), Vector2(w * 0.65, y), Ui.NEUTRAL, 6.0)
		line.draw_line(Vector2(w * 0.65, y), Vector2(w - 4, y), Ui.FAIR, 6.0)
		var x := remap(float(Game.g.standing), -100.0, 100.0, 8.0, w - 8.0)
		line.draw_circle(Vector2(x, y), 9.0, Ui.NIGHT, true, -1.0, true)
		line.draw_circle(Vector2(x, y), 7.0, Ui.GOLD, true, -1.0, true))
	live(func() -> void: line.queue_redraw())
	add_child(Ui.card([
		Ui.row([Ui.text("Known as a shark", 13, Ui.DIM), Ui.label("Known as fair", 13, Ui.DIM)]), line,
		said(func() -> String: return "The name moves toward the terms you lend on, and it decides who will back the next heir. It's worth %s times the first one's: every loan is that much bigger. The next heir gets %s." % [Ui.times(float(Game.g.renown)), Ui.times(House.next_renown(Game.g))], 13, Ui.DIM, "text", true)]))


func _steward() -> void:
	var on: bool = Game.g.steward.on
	var pieces: Array = [Ui.button("The steward decides for you" if on else "Let a steward decide for you", func() -> void:
		Game.act(func() -> void: Game.g.steward.on = not Game.g.steward.on), Color("2f5a41") if on else Ui.RAISED)]
	if on:
		var row := Ui.row([], 6)
		for leaning: String in Lending.TERMS:
			var mine: bool = Game.g.steward.leaning == leaning
			row.add_child(Ui.button(leaning.capitalize(), func() -> void:
				Game.act(func() -> void: Game.g.steward.leaning = leaning), Ui.lane_color(leaning) if mine else Ui.RAISED, Ui.INK if mine else Ui.INK_LIGHT))
		pieces.append(row)
		var report: Array = Game.g.steward.report
		for r: Dictionary in report.slice(-5):
			pieces.append(Ui.text("%d: %s" % [VrakiDate.year(int(r.d)), r.t], 13, Ui.DIM))
	pieces.append(Ui.text("It plays safer than you would and keeps a fifth of what it earns. It only works while the game is open.", 13, Ui.DIM))
	add_child(Ui.card(pieces))


func _traditions() -> void:
	var have: Array = Mods.traditions().filter(func(t: Dictionary) -> bool: return int(Game.g.traditions.get(t.id, 0)) > 0)
	if have.is_empty():
		add_child(Ui.card([Ui.text("No traditions yet. Every heir adds one, for good.", 13, Ui.DIM)]))
		return
	var pieces: Array = [Ui.text("Traditions", 13, Ui.DIM)]
	for t: Dictionary in have:
		var n := int(Game.g.traditions[t.id])
		pieces.append(Ui.text(t.name + (" ×%d" % n if n > 1 else ""), 15, Ui.GOLD, "bold"))
		pieces.append(Ui.text(t.about, 13, Ui.DIM))
	add_child(Ui.card(pieces))
