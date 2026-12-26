class_name StewardWindow
extends RefCounted
## A steward's own page: how much they trust you and why, what they brought,
## who comes after them, the towns they run, and what you can tell them.


static func open(over: Control, seat: String) -> Modal:
	var scene := over.get_tree().current_scene
	var m := Modal.open(scene, [], true)
	var again := func() -> void:
		if not Game.playing() or not Stewards.all_of(Game.g).has(seat):
			m.close()
		else:
			_show(m, scene, seat)
	Game.changed.connect(again)
	m.closed.connect(func() -> void: Game.changed.disconnect(again))
	_show(m, scene, seat)
	return m


static func _show(m: Modal, scene: Node, seat: String) -> void:
	var g := Game.g
	var b: Dictionary = g.stewards[seat]
	var all := Stewards.people_of(seat)
	var year := VrakiDate.year(int(g.day))
	var p := int(b.who)
	Ui.empty(m.body)
	for piece: Control in StewardCard.head(seat, 22, 96.0):
		m.body.add_child(piece)
	var first: Array = [Chip.of({"icon": "hat", "name": Vraki.town_name(seat), "value": Words.say("since {year}", {"year": VrakiDate.year(int(b.since))}), "about": Words.say("Runs {town} for you since {year}.", {"town": Vraki.town_name(seat), "year": VrakiDate.year(int(b.since))})})]
	if int(b.get("line", 1)) > 1:
		# i18n: {n} is the plain number, for languages that don't say "3rd"
		first.append(Chip.of({"icon": "people", "name": Words.say("{nth} of the family", {"nth": VrakiDate.ordinal(int(b.line)), "n": int(b.line)}), "tone": "good", "about": Words.say("How many of the same family have run this city for you, one after another.")}))
	m.body.add_child(Chip.row(first + (StewardCard.traits(all, p) if all != null else [])))
	for piece: Control in StewardCard.raise(seat):
		m.body.add_child(piece)
	m.body.add_child(_trust(g, seat, b))
	m.body.add_child(_money(b, all, p))
	if Market.is_open(g):
		m.body.add_child(MarketSheet.lessons(seat))
	m.body.add_child(_next(scene, g, seat, all, year))
	m.body.add_child(_towns(g, seat))
	var grows: bool = b.grows
	m.body.add_child(Ui.column([
		Act.make(Words.say("May make offices bigger") if grows else Words.say("Let them make offices bigger"), func() -> void:
			Game.act(func() -> void: Game.g.stewards[seat].grows = not grows), [], Color("2f5a41") if grows else Ui.RAISED, "up"),
		Ui.text(Words.say("One office at a time, with no more than a quarter of the money you have.") if grows else Words.say("They leave the offices as they are."), 13, Ui.DIM)], 4))
	var report: Array = (b.report as Array).duplicate()
	report.reverse()
	if not report.is_empty():
		m.body.add_child(Fold.make("hired-report", Words.say("What they wrote down"), func() -> Array:
			return report.map(func(r: Dictionary) -> Control: return Ui.text(Ui.titled(str(VrakiDate.year(int(r.d))), News.steward_words(r)), 13, Ui.INK_LIGHT)), [Chip.of({"icon": "book", "value": str(report.size())})], "book"))
	m.body.add_child(Ui.row([
		Ui.button(Words.say("Let them go"), func() -> void:
			Modal.ask(scene, Words.say("Let them go?"), Words.say("Nobody will run {town} and the villages that follow it until you hire somebody else. What you paid to hire them is gone.", {"town": Vraki.town_name(seat)}), Words.say("Let them go"), func() -> void: Game.act(func() -> void: Stewards.dismiss(Game.g, seat)))),
		Ui.main_button(Words.say("Close"), m.close)]))


static func _trust(g: Dictionary, seat: String, b: Dictionary) -> Control:
	var r: Dictionary = Stewards.rules().trust
	var bar := Ui.marked_bar([float(r.leaves), float(r.low), float(r.high)], Chip.tone_color(StewardCard.trust_tone(b)))
	bar.value = float(b.trust)
	var chips: Array = Stewards.reasons(g, seat).map(func(e: Dictionary) -> Dictionary:
		var words := _why(str(e.id))
		return {"icon": "up" if e.n > 0.0 else "down", "name": words, "value": Words.say("+{n}", {"n": roundi(e.n)}) if e.n > 0.0 else Words.say("−{n}", {"n": roundi(-e.n)}), "tone": "good" if e.n > 0.0 else "bad", "about": Words.say("Trust moves a little every year, toward what all of these add up to.")})
	return Ui.card([Ui.row([StewardCard.trust(b), bar]), Chip.rows(chips)])


static func _why(id: String) -> String:
	match id:
		"name": return Words.say("Likes your name")
		"name-against": return Words.say("Dislikes your name")
		"years": return Words.say("Years together")
		"against": return Words.say("Terms against their nature")
		"kin-forgiven": return Words.say("You forgave their family")
		"kin-handed": return Words.say("You handed one of their family to Forway")
		"kin-seized": return Words.say("You took a shop from their family")
		"nature": return Words.say("Trusts easily")
	return Words.say("Hard to win over")


static func _money(b: Dictionary, all: People, p: int) -> Control:
	var chips: Array = [StewardCard.keeps(Stewards.share_now(b)), StewardCard.loses(Stewards.skill_now(Game.g, b))]
	# Somebody sly doesn't say it. The numbers below still add up.
	if Stewards.missing(b) >= 0.005 and (all == null or not Stewards.is_(all, p, "silent")):
		chips.append(Chip.make("hired-missing", Words.percent(roundf(Stewards.missing(b) * 100.0) / 100.0)))
	if all != null:
		chips.append(StewardCard.leaning(all, p))
	var last: Array = b.last
	var sums := func(three: Array) -> Array:
		return [[Words.say("Brought the house"), three[0]], [Words.say("Kept for themselves"), three[1]], [Words.say("Lost on the way"), three[2]]].map(func(f: Array) -> Control:
			return Ui.row([Ui.text(f[0], 14, Ui.DIM), Ui.label(Balls.words(float(f[1])), 14, Ui.INK_LIGHT, "bold")]))
	return Ui.card([Chip.row(chips), Ui.text(Words.say("Last year") if not last.is_empty() else Words.say("This year so far"), 13, Ui.DIM)] + sums.call(last if not last.is_empty() else [b.earned, b.kept, b.lost]))


static func _next(scene: Node, g: Dictionary, seat: String, all: People, year: int) -> Control:
	if all == null:
		return Ui.gap()
	var p := int(g.stewards[seat].who)
	var next := Stewards.heir(g, seat, year)
	var pieces: Array = [Ui.text(Words.say("Next in line"), 13, Ui.DIM)]
	if next < 0:
		pieces.append(Ui.text(Words.say("Nobody in the family is old enough today."), 14))
	else:
		pieces += [Face.beside(all, next, 56.0, [BorrowerCard.name_line(all, next, year), BorrowerCard.about_line(all, next, year)]), Chip.row(StewardCard.traits(all, next))]
	var family := Ui.button(Words.say("Family"), func() -> void: FamilyWindow.open(scene, all, p))
	family.size_flags_horizontal = Control.SIZE_SHRINK_END
	family.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	family.autowrap_mode = TextServer.AUTOWRAP_OFF
	return Ui.card([Ui.row([Ui.column(pieces, 3), family])])


## Every town they run or could run, with a switch for each.
static func _towns(g: Dictionary, seat: String) -> Control:
	var mine := Stewards.towns_of(g, seat)
	var back: Array = (g.towns as Dictionary).keys().filter(func(id: String) -> bool:
		return g.towns[id].get("mine", false) and Mods.nearest_steward(g, id) == seat)
	return Fold.make("hired-towns", Words.say("Towns they run"), func() -> Array:
		return (mine + back).map(func(id: String) -> Control:
			var yours: bool = id in back
			var b := Ui.button(Words.say("Give it back") if yours else Words.say("Run it yourself"), func() -> void:
				Game.act(func() -> void: Stewards.run_yourself(Game.g, id, not yours)))
			b.size_flags_horizontal = Control.SIZE_SHRINK_END
			b.autowrap_mode = TextServer.AUTOWRAP_OFF
			return Ui.row([Ui.text(Vraki.town_name(id), 14, Ui.DIM if yours else Ui.INK_LIGHT), Chip.of(BackerCard.lane_chip(g.towns[id].terms)), b])),
		[Chip.of({"icon": "office", "value": str(mine.size())})], "office")
