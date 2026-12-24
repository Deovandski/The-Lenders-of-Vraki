class_name CouncilScreen
extends Control
## The council, every five years: the clock stops, Forway's bill is settled,
## one question is answered, and every thirty years an heir takes the chair.

var _box := VBoxContainer.new()
var _scroll: ScrollContainer
var _card := PanelContainer.new()
var _backer := ""
var _tradition := ""
var _told := Label.new()


func _ready() -> void:
	theme = Ui.theme()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var dark := ColorRect.new()
	dark.color = Color(Ui.NIGHT, 0.88)
	dark.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(dark)
	add_child(_card)
	_card.add_theme_stylebox_override("panel", Ui.box(Ui.ROOM, 12, Ui.GOLD, 1, 14))
	_box.add_theme_constant_override("separation", 10)
	_box.size_flags_horizontal = SIZE_EXPAND_FILL
	_scroll = Ui.scroll(_box)
	_card.add_child(_scroll)
	resized.connect(_fit)
	_fit()
	Game.changed.connect(_build)
	_build()


func _fit() -> void:
	_card.size = Vector2(minf(520.0, size.x - 20.0), size.y - 20.0)
	_card.position = ((size - _card.size) / 2.0).round()


func _process(_delta: float) -> void:
	if is_instance_valid(_told) and Game.steward_in >= 0.0:
		_told.text = Words.say("The steward holds this council in {n} s.", {"n": ceili(Game.steward_in)})


func _build() -> void:
	var g := Game.g
	if g.is_empty() or (g.council as Dictionary).is_empty() or g.over != "":
		return
	var c: Dictionary = g.council
	var held := _scroll.scroll_vertical
	Ui.empty(_box)
	_box.add_child(Ui.title(Words.say("The council of {year}", {"year": VrakiDate.year(int(g.day))}), 26))
	if Game.steward_in >= 0.0:
		_told = Ui.text("", 14, Ui.GOLD)
		_box.add_child(Ui.row([_told, Ui.button(Words.say("I'll do it"), func() -> void:
			Game.steward_in = -1.0
			_build())]))
	_box.add_child(Ui.text(Words.say("Five years in the book, and {money} earned. The clock waits for you.", {"money": Balls.words(float(c.earned))}), 14, Ui.DIM))
	_bill(g, c)
	if c.settled:
		if not c.answered:
			_box.add_child(BookSheet.question(Choices.event("councils", c.event), func(i: int) -> void:
				Sound.play("answer")
				Game.act(func() -> void: House.answer(Game.g, i))))
		elif c.heir:
			_heir(g, c)
		else:
			_box.add_child(Ui.main_button(Words.say("Read how it ended") if c.last else Words.say("Back to work"), func() -> void:
				Sound.play("go")
				Game.close_council()))
	_box.add_child(Ui.button(Words.say("Save here"), func() -> void:
		if Saves.save_as_new(Game.g):
			Sound.play("save")
			Toasts.say(Words.say("Saved. The game also saves itself at every council."))))
	_scroll.set_deferred("scroll_vertical", held)


# ---------------------------------------------------------------- the bill

func _bill(g: Dictionary, c: Dictionary) -> void:
	if c.settled:
		_box.add_child(Ui.card([Ui.text(Words.say("The bill: settled") if not g.forway.called_in else Words.say("The bill: called in. You owe {money}.", {"money": Balls.words(float(g.forway.arrears))}), 15, Ui.GOOD if not g.forway.called_in else Ui.BAD, "bold"), _have(g)]))
		_extras(g)
		return
	var due := Forway.due(g)
	var all := due + float(g.forway.arrears)
	var pieces: Array = [Ui.row([Ui.text(Words.say("Forway's bill"), 17, Ui.INK_LIGHT, "title"), Ui.label(Balls.words(due), 17, Ui.GOLD, "bold")])]
	if float(g.forway.arrears) > 0.0:
		pieces.append(Ui.row([Ui.text(Words.say("Still owed from last time"), 14, Ui.BAD), Ui.label(Balls.words(float(g.forway.arrears)), 15, Ui.BAD, "bold")]))
	pieces.append(_have(g))
	var short := float(g.money) < all
	if short:
		pieces.append(Ui.text(Words.say("There isn't enough. You already owe from last time, so this ends the house.") if g.forway.called_in else Words.say("There isn't enough. Forway will call in the rest, and take nine tenths of what you earn until it's paid."), 14, Ui.BAD))
		if Forway.can_borrow(g) and float(g.money) + Forway.loan_offer(g) >= all:
			pieces.append(Ui.button(Words.say("Borrow {money} from Forway to pay Forway", {"money": Balls.words(Forway.loan_offer(g))}), func() -> void:
				Sound.play("gift")
				Game.act(func() -> void: Forway.borrow(Game.g))))
	pieces.append(Ui.main_button(Words.say("Pay {money}", {"money": Balls.words(minf(all, float(g.money)))}) if all >= 1.0 else Words.say("Nothing to pay"), func() -> void:
		if minf(all, float(Game.g.money)) >= 1.0:
			Sound.play("paid")
		Game.act(func() -> void: House.settle(Game.g, true))))
	if not g.forway.called_in and all >= 1.0:
		pieces.append(Ui.button(Words.say("Don't pay"), func() -> void:
			Modal.ask(self, Words.say("Don't pay Forway?"), Words.say("It calls the debt in at once and takes nine tenths of everything you earn. If any of it is left after the next council, the house is finished for good."), Words.say("Don't pay"), func() -> void: Game.act(func() -> void: House.settle(Game.g, false)))))
	_box.add_child(Ui.card(pieces))
	_extras(g)


func _have(g: Dictionary) -> Control:
	# i18n: How much money the house has
	return Ui.row([Ui.text(Words.say("In the house"), 14, Ui.DIM), Ui.label(Balls.words(float(g.money)), 15, Ui.INK_LIGHT, "bold")])


func _extras(g: Dictionary) -> void:
	if Forway.most_ire(g) >= 10.0:
		var cost := Forway.bribe_cost(g)
		var b := Ui.button(Words.say("A gift for the right desk") + "\n" + Balls.words(cost), func() -> void:
			Sound.play("gift")
			Game.act(func() -> void: Forway.bribe(Game.g)))
		b.disabled = float(g.money) < cost
		_box.add_child(Ui.card([Ui.text(Words.say("The angriest region is at {ire} of 100. A gift takes {n} off everywhere, and the next one costs more.", {"ire": roundi(Forway.most_ire(g)), "n": int(Forway.rules().bribe.calms)}), 14), b]))
	if Forway.can_lend(g) and not g.council.last and Forway.lend_offer(g) >= 1.0:
		_box.add_child(Ui.card([Ui.text(Words.join([Words.say("Forway needs money, and it would rather ask you than its citizens."), Words.say("It owes you {money} already.", {"money": Balls.words(float(g.forway.owes))}) if float(g.forway.owes) > 0.0 else ""]), 14),
			Ui.button(Words.say("Lend Forway {money}", {"money": Balls.words(Forway.lend_offer(g))}), func() -> void:
				Sound.play("gift")
				Game.act(func() -> void: Forway.lend(Game.g)))]))


# ---------------------------------------------------------------- the heir

func _heir(g: Dictionary, c: Dictionary) -> void:
	var year := VrakiDate.year(int(g.day))
	_box.add_child(Ui.title(Words.say("The heir takes the chair"), 21))
	_box.add_child(Ui.text(Words.join([
		Words.say("Your backers are gone, and so is your place at the table.") if c.early else "",
		Words.say("Putting the guild back in the book costs {money}. The heir gets {share} of the money, every office a little smaller, and the family name, worth {times} times the first one's now.", {"money": Balls.words(House.fee()), "share": Words.percent(roundf(House.inherits(g) * 100.0) / 100.0), "times": Ui.times(House.next_renown(g))})]), 14))
	if float(g.money) + Lending.lent_out(g) < House.fee():
		_box.add_child(Ui.text(Words.say("Even with every loan called back, there isn't enough for that. The name ends here."), 15, Ui.BAD, "bold"))
	if not (c.offers as Array).is_empty():
		_box.add_child(Ui.text(Words.say("What did the family learn?"), 16, Ui.INK_LIGHT, "bold"))
		if not _tradition in c.offers:
			_tradition = ""
		for t: Dictionary in Mods.traditions():
			if t.id in c.offers:
				var on: bool = t.id == _tradition
				_box.add_child(Ui.button(Words.of(t.name) + "\n" + Words.of(t.about), func() -> void:
					_tradition = t.id
					_build(), Ui.GOLD if on else Ui.RAISED, Ui.INK if on else Ui.INK_LIGHT))
	_box.add_child(Ui.text(Words.say("Who stands behind the house?"), 16, Ui.INK_LIGHT, "bold"))
	_box.add_child(Ui.text(Words.say("These would have you, going by your name in {year}.", {"year": year}), 13, Ui.DIM))
	for b: Dictionary in Backers.offers(g, year, int(g.generation) + 1):
		_box.add_child(BackerCard.make(b, year, "", false, func() -> void:
			_backer = b.id
			_build(), b.id == _backer))
	var go := Ui.main_button(Words.say("Hand over the book"), func() -> void:
		Game.act(func() -> void:
			if House.succeed(Game.g, _backer, _tradition):
				Sound.play("heir")))
	go.disabled = _backer == "" or (_tradition == "" and not (c.offers as Array).is_empty())
	if go.disabled:
		go.text = Words.say("Pick what they learned and a backer")
	_box.add_child(go)
