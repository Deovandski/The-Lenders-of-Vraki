class_name EndingScreen
extends Control
## How it ended: in 1390, or before.

signal done

## A finished house to look at instead of the running one: Dev Mode's.
var shown := {}


func _ready() -> void:
	theme = Ui.theme()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var g: Dictionary = Game.g if shown.is_empty() else shown
	var lost: bool = g.over != ""
	var how: Dictionary = Db.data("endings").game_overs.get(g.over, {}) if lost else House.ending(g.ending)
	var dark := ColorRect.new()
	dark.color = Color(Ui.NIGHT, 0.94)
	dark.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(dark)
	var card := CenterContainer.new()
	card.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(card)
	var facts: Array = [
		[Words.say("The house stood for"), Words.count("{n} year", "{n} years", VrakiDate.year(int(g.day)) - VrakiDate.first_year())],
		[Words.say("Heads of the house"), str(int(g.generation))],
		[Words.say("Earned"), Balls.words(float(g.lifetime))],
		[Words.say("Offices at the end"), str(g.towns.size())],
		[Words.say("Loans paid back"), Balls.number(g.stats.get("loans_paid", 0))],
	]
	var box := Ui.paper([
		Ui.text(Words.say("Game over") if lost else VrakiDate.words(int(g.day)), 14, Color("8a4438") if lost else Color("6b5147"), "bold"),
		Ui.text(Words.of(how.get("name", "")), 26, Ui.INK, "title"), Ui.text(Words.of(how.get("text", "")), 16, Ui.INK)]
		+ facts.map(func(f: Array) -> Control: return Ui.row([Ui.text(f[0], 14, Color("6b5147")), Ui.label(f[1], 14, Ui.INK, "bold")]))
		+ _world(g)
		+ ([Ui.text(Words.say("This is final, but every save you made is still there."), 13, Color("6b5147"))] if lost else [])
		+ [Ui.main_button(Words.say("Back to the title") if shown.is_empty() else Words.say("Close"), func() -> void: done.emit())])
	if shown.is_empty():
		# i18n: Opens the graphs of the whole game
		var look := Ui.button(Words.say("See how it went"), _stats)
		var all := box.get_child(0)
		all.add_child(look)
		all.move_child(look, -2)
	box.custom_minimum_size.x = minf(420.0, get_viewport_rect().size.x - 28.0)
	card.add_child(box)


## How this world differs from the one without you.
func _world(g: Dictionary) -> Array:
	var changed := RivalsSheet.changes(g)
	if changed.is_empty():
		return [] if g.over != "" else [Ui.text(Words.say("The world went its own way. Only the book is different."), 13, Color("6b5147"))]
	var box := Ui.box(Ui.ROOM, 8, Ui.EDGE, 1, 8)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", box)
	var most := 8
	var chips := changed.slice(-most)
	if changed.size() > most:
		chips.append({"icon": "book", "value": Words.say("+{n}", {"n": changed.size() - most})})
	panel.add_child(Chip.rows(chips))
	return [Ui.text(Words.say("The world isn't what it would have been without you:"), 13, Color("6b5147")), panel]


## All of it as graphs, over the letter.
func _stats() -> void:
	StatsScreen.page = "worth"
	StatsScreen.span = "all"
	var stats := StatsScreen.new()
	stats.closed.connect(stats.queue_free)
	add_child(stats)
	stats.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
