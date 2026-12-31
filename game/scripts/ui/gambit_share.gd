class_name GambitShare
extends RefCounted
## Giving a list of gambits to somebody else, and using one of theirs. It travels
## as text (GambitText), so the player sends it any way they like, and the game
## itself sends nothing.


static func export(over: Node, seat: String) -> Modal:
	var g := Game.g
	var way := Gambits.about_way(Gambits.way(g, seat))
	var box := _box(GambitText.write(way.id, Gambits.of(g, seat)))
	box.editable = false
	var m := Modal.open(over, [
		Ui.title(Words.say("Export gambits")),
		Chip.row([GambitCard.way_chip(way), Chip.of({"icon": "list", "name": Words.say("Gambits"), "value": str(Gambits.of(g, seat).size()), "about": Words.of(way.about)})]),
		Ui.text(Words.say("Send this text to anybody. They press Import on their own page of gambits."), 14, Ui.DIM),
		box])
	m.body.add_child(Ui.main_button(Words.say("Copy"), func() -> void:
		DisplayServer.clipboard_set(box.text)
		Toasts.say(Words.say("Copied"))))
	m.body.add_child(Ui.button(Words.say("Close"), m.close))
	return m


## `text`: what's in the box already.
static func import(over: Node, seat: String, text := "") -> Modal:
	var box := _box(text)
	box.placeholder_text = Words.say("Paste gambits here")
	var seen := Ui.column([], 6)
	var got := {}
	var m := Modal.open(over, [])
	var use := Ui.main_button(Words.say("Use these gambits"), func() -> void:
		m.close()
		if not Game.playing():
			return
		GambitWindow._open = -1
		Game.act(func() -> void: Gambits.take(Game.g, seat, got.way, got.list))
		Toasts.say(Words.say("Gambits imported")))
	var look := func() -> void:
		got.merge(GambitText.read(box.text), true)
		use.disabled = got.wrong != ""
		Ui.empty(seen)
		for c: Control in _seen(seat, got, box.text.strip_edges() == ""):
			seen.add_child(c)
	box.text_changed.connect(look)
	for c: Control in [
			Ui.title(Words.say("Import gambits") if seat == Gambits.HOUSE else Words.say("Import gambits for {town}", {"town": Vraki.town_name(seat)})),
			box,
			Act.make(Words.say("Paste"), func() -> void: Clip.read(Words.say("Paste gambits here"), func(pasted: String) -> void:
				if is_instance_valid(box) and pasted != "":
					box.text = pasted
					look.call()), [], Ui.RAISED, "in"),
			seen, use, Ui.button(Words.say("Not now"), m.close)]:
		m.body.add_child(c)
	look.call()
	return m


## What's in the text, before anything changes.
static func _seen(seat: String, got: Dictionary, blank: bool) -> Array:
	if blank:
		return [Ui.text(Words.say("You see what's in it first. Nothing changes until you use it."), 14, Ui.DIM)]
	match got.wrong:
		"none": return [Ui.text(Words.say("There are no gambits in this text."), 14, Ui.BAD)]
		"cut": return [Ui.text(Words.say("The end of this text is missing. Copy all of it, up to the word \"end\"."), 14, Ui.BAD)]
		"newer": return [Ui.text(Words.say("These gambits come from a newer version of the game."), 14, Ui.BAD)]
	var chips: Array = [GambitCard.way_chip(Gambits.about_way(got.way))]
	if Gambits.loses(Game.g, seat, got.way, got.list):
		chips.append(Chip.make("gambit-replaces"))
	if got.left > 0:
		chips.append(Chip.make("gambit-unknown", str(got.left)))
	var out: Array = [Chip.row(chips)]
	for i: int in got.list.size():
		out.append(GambitCard.line(Game.g, seat, got.list, i))
	return out


static func _box(text: String) -> TextEdit:
	var box := TextEdit.new()
	box.custom_minimum_size.y = 120
	box.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	box.text = text
	return box
