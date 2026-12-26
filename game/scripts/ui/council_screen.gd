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
	var words := Words.say("Five years in the book, and {money} earned. The clock waits for you.", {"money": Balls.words(float(c.earned))})
	_box.add_child(Chip.rows([
		{"kind": "earned", "pearls": float(c.earned), "value": Balls.change(float(c.earned)), "more": [words]},
		{"icon": "clock", "name": Words.say("Stopped"), "about": words}] + Effects.house(g).filter(func(e: Dictionary) -> bool: return Effects.tone_of(e) == "bad" and not e.has("until"))))
	_bill(g, c)
	for asks: Control in StewardCard.on_council():
		_box.add_child(asks)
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
		var chips := _have(g)
		if g.forway.called_in:
			chips.push_front({"kind": "arrears", "pearls": float(g.forway.arrears), "value": Ui.short(float(g.forway.arrears))})
		else:
			chips.push_front({"icon": "bill", "name": Words.say("The bill: settled"), "tone": "good", "about": Words.say("Forway's bill is paid.")})
		_box.add_child(Chip.rows(chips))
		_extras(g)
		return
	var due := Forway.due(g)
	var all := due + float(g.forway.arrears)
	var pieces: Array = [Ui.row([Ui.text(Words.say("Forway's bill"), 17, Ui.INK_LIGHT, "title"), Ui.label(Balls.words(due), 17, Ui.GOLD, "bold")])]
	if float(g.forway.arrears) > 0.0:
		pieces.append(Ui.row([Ui.text(Words.say("Still owed from last time"), 14, Ui.BAD), Ui.label(Balls.words(float(g.forway.arrears)), 15, Ui.BAD, "bold")]))
	pieces.append(Chip.rows(_have(g)))
	var short := Vault.all(g) < all
	if short:
		pieces.append(Ui.text(Words.say("There isn't enough. You already owe from last time, so this ends the house.") if g.forway.called_in else Words.say("There isn't enough. Forway will call in the rest, and take nine tenths of what you earn until it's paid."), 14, Ui.BAD))
		if Forway.can_borrow(g) and Vault.all(g) + Forway.loan_offer(g) >= all:
			pieces.append(Ui.button(Words.say("Borrow {money} from Forway to pay Forway", {"money": Balls.words(Forway.loan_offer(g))}), func() -> void:
				Sound.play("gift")
				Game.act(func() -> void: Forway.borrow(Game.g))))
	pieces.append(Ui.main_button(Words.say("Pay {money}", {"money": Balls.words(minf(all, Vault.all(g)))}) if all >= 1.0 else Words.say("Nothing to pay"), func() -> void:
		if minf(all, Vault.all(Game.g)) >= 1.0:
			Sound.play("paid")
		Game.act(func() -> void: House.settle(Game.g, true))))
	if not g.forway.called_in and all >= 1.0:
		pieces.append(Ui.button(Words.say("Don't pay"), func() -> void:
			Modal.ask(self, Words.say("Don't pay Forway?"), Words.say("Forway takes it out of what you store with it. What's missing after that is called in, and any of it that's left after the next council finishes the house for good.") if Vault.stored(g) >= 1.0 else Words.say("It calls the debt in at once and takes nine tenths of everything you earn. If any of it is left after the next council, the house is finished for good."), Words.say("Don't pay"), func() -> void: Game.act(func() -> void: House.settle(Game.g, false)))))
	_box.add_child(Ui.card(pieces))
	_extras(g)


func _have(g: Dictionary) -> Array:
	var out: Array = [{"kind": "in-the-house", "pearls": float(g.money), "value": Ui.short(float(g.money))}]
	if Vault.stored(g) >= 1.0:
		out.append({"kind": "stored", "pearls": Vault.stored(g), "value": Ui.short(Vault.stored(g))})
	return out


func _extras(g: Dictionary) -> void:
	if Forway.most_ire(g) >= 10.0:
		var cost := Forway.bribe_cost(g)
		var b := Act.make(Words.say("A gift for the right desk"), func() -> void:
			Sound.play("gift")
			Game.act(func() -> void: Forway.bribe(Game.g)), [{"pearls": cost, "value": Ui.short(cost)}], Ui.RAISED, "hat")
		b.disabled = float(g.money) < cost
		var most := roundi(Forway.most_ire(g))
		var words := Words.say("The angriest region is at {ire} of 100. A gift takes {n} off everywhere, and the next one costs more.", {"ire": most, "n": int(Forway.rules().bribe.calms)})
		_box.add_child(Ui.card([b, Chip.rows([
			{"kind": "ire", "value": Words.say("−{n}", {"n": int(Forway.rules().bribe.calms)}), "tone": "good", "more": [words]},
			{"kind": "ire", "name": Words.say("The most now"), "value": str(most), "tone": "warn", "more": [words]},
			{"kind": "bribe-again", "value": Words.say("+{n}", {"n": Words.percent(float(Forway.rules().bribe.grows) - 1.0)})}])]))
	if Forway.can_lend(g) and not g.council.last and Forway.lend_offer(g) >= 1.0:
		_box.add_child(Ui.card([Ui.text(Words.join([Words.say("Forway needs money, and it would rather ask you than its citizens."), Words.say("It owes you {money} already.", {"money": Balls.words(float(g.forway.owes))}) if float(g.forway.owes) > 0.0 else ""]), 14),
			Ui.button(Words.say("Lend Forway {money}", {"money": Balls.words(Forway.lend_offer(g))}), func() -> void:
				Sound.play("gift")
				Game.act(func() -> void: Forway.lend(Game.g)))]))


# ---------------------------------------------------------------- the heir

func _heir(g: Dictionary, c: Dictionary) -> void:
	var year := VrakiDate.year(int(g.day))
	_box.add_child(Ui.title(Words.say("The heir takes the chair"), 21))
	var share := Words.percent(roundf(House.inherits(g) * 100.0) / 100.0)
	var chips: Array = [
		{"kind": "fee", "pearls": House.fee(), "value": Words.say("−{n}", {"n": Ui.short(House.fee())})},
		{"kind": "keeps", "value": share},
		{"kind": "office-shrinks", "value": Effects.change(float(Lending.eco().inherit_levels) - 1.0)},
		{"kind": "renown", "value": Words.say("×{n}", {"n": Ui.times(House.next_renown(g))})}]
	if Vault.stored(g) >= 1.0:
		chips.insert(2, {"kind": "stored-goes-on", "pearls": Vault.goes_on(g, House.inherits(g)), "value": Ui.short(Vault.goes_on(g, House.inherits(g)))})
	if not (g.get("influence", {}) as Dictionary).is_empty():
		chips.append({"kind": "influence", "value": Effects.change(float(Influence.rules().heir) - 1.0), "tone": "bad"})
	if c.early:
		chips.push_front({"icon": "warning", "name": Words.say("Before its time"), "tone": "bad", "about": Words.say("Your backers are gone, and so is your place at the table.")})
	_box.add_child(Chip.rows(chips))
	_box.add_child(Fold.make("heir", Words.say("What an heir gets"), func() -> Array:
		return [Ui.text(Words.say("Putting the guild back in the book costs {money}. The heir gets {share} of the money, every office a little smaller, and the family name, worth {times} times the first one's now.", {"money": Balls.words(House.fee()), "share": share, "times": Ui.times(House.next_renown(g))}), 14)], [], "info"))
	if Vault.all(g) + Lending.lent_out(g) < House.fee():
		_box.add_child(Ui.text(Words.say("Even with every loan called back, there isn't enough for that. The name ends here."), 15, Ui.BAD, "bold"))
	if not (c.offers as Array).is_empty():
		_box.add_child(Ui.text(Words.say("What did the family learn?"), 16, Ui.INK_LIGHT, "bold"))
		if not _tradition in c.offers:
			_tradition = ""
		for t: Dictionary in Mods.traditions():
			if t.id in c.offers:
				var on: bool = t.id == _tradition
				_box.add_child(Ui.card([Ui.button(Words.of(t.name), func() -> void:
					_tradition = t.id
					_build(), Ui.GOLD if on else Ui.RAISED, Ui.INK if on else Ui.INK_LIGHT),
					Chip.rows(Effects.of_tradition(t).map(func(e: Dictionary) -> Dictionary: return e.merged({"more": [Words.of(t.about)]})))], Ui.ROOM, Ui.GOLD if on else Ui.EDGE))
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
