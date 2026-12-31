class_name GuideList
extends RefCounted
## Every quest of the guide in a list: what's done, what's on, and what comes.
## Opened from the guide's card and from the menu, also when it's long over.


static func open(over: Control) -> Modal:
	var g := Game.g
	var on := Tutorial.on(g)
	var now := Tutorial.now(g)
	var done: Array = g.guide.done if on else []
	# i18n: The guide for somebody new to the game, and the list of its quests
	var m := Modal.open(over, [Ui.title(Words.say("First steps"))])
	for q: Dictionary in Tutorial.quests():
		if Tutorial.fits(g, q.id):
			m.body.add_child(_line(q, q.id in done, q.id == now, not on))
	# Only something that goes wrong brings these up.
	for side: Dictionary in Tutorial.data().side:
		if not on or now == side.id or side.id in done:
			m.body.add_child(_line(side, side.id in done and now != side.id, now == side.id, not on))
	if on:
		m.body.add_child(Ui.row([
			Ui.button(Words.say("Close the guide"), func() -> void:
				m.close()
				Guide.close()),
			Ui.main_button(Words.say("Go on"), m.close)]))
	else:
		m.body.add_child(Ui.row([
			Ui.button(Words.say("Close"), m.close),
			Ui.main_button(Words.say("Guide me"), func() -> void:
				m.close()
				Game.act(func() -> void: Tutorial.begin(Game.g)))]))
	return m


## `open_`: no guide is on, so all of it can be read.
static func _line(q: Dictionary, done: bool, now: bool, open_: bool) -> Control:
	var color := Ui.GOLD if now or open_ else (Ui.GOOD if done else Ui.DIM)
	var words: Array = [Ui.text(Words.of(q.name), 15, color, "bold")]
	if now or open_:
		words.append(Ui.text(Tutorial.text(Game.g, q.id), 13))
	var line := Ui.row([Glyph.of("check" if done else str(q.icon), 17.0, color), Ui.column(words, 1)], 10)
	return Ui.card([line], Ui.RAISED, Ui.GOLD) if now else line
