class_name BookSheet
extends Sheet
## The house's book of days: the question of the year, and what people talk
## about, from council to council. The newest years are open; the rest is there
## to read.

const COLORS := {"bad": Ui.BAD, "good": Ui.GOOD, "forway": Ui.GOLD, "rival": Ui.RIVAL, "world": Ui.PAPER, "family": Ui.INK_LIGHT, "office": Ui.INK_LIGHT}
const SIGNS := {"bad": "warning", "good": "star", "forway": "tower", "rival": "fin", "world": "flag", "family": "crown", "office": "office"}

## Only this kind of news, or "" for all of it.
var _only := ""


func shape() -> Variant:
	var news: Array = Game.g.news
	return [Game.g.yearly, news.size(), news[-1] if not news.is_empty() else {}]


## What a kind of news is called on its chip.
static func kind_name(kind: String) -> String:
	match kind:
		# i18n: The kinds of news in the book, one word each if you can
		"bad": return Words.say("Trouble")
		"good": return Words.say("Good news")
		"forway": return Words.named("Forway")
		"rival": return Words.say("Rivals")
		"world": return Words.say("The world")
		"family": return Words.say("Family")
	return Words.say("Offices")


func build() -> void:
	add_child(Ui.title(Words.say("The book"), 24))
	var e := Choices.yearly(Game.g)
	if e.is_empty():
		add_child(Chip.rows([{"icon": "pen", "name": Words.say("No question now"), "about": Words.say("At every gathering, in Paulin, there's a small question for the house. It waits here until the next one.")}]))
	else:
		add_child(question(e, func(i: int) -> void:
			Sound.play("answer")
			Game.act(func() -> void: Choices.answer_yearly(Game.g, i))))
	var news: Array = (Game.g.news as Array).duplicate()
	news.reverse()
	var kinds := _counts(news)
	if kinds.size() > 1:
		add_child(Chip.rows(kinds.keys().map(func(k: String) -> Dictionary: return {"icon": SIGNS.get(k, "info"), "name": kind_name(k), "value": str(kinds[k]), "color": Ui.GOLD if k == _only else Ui.DIM, "press": func() -> void:
			_only = "" if _only == k else k
			rebuild()})))
	var every := int(VrakiDate.config().council_years)
	var spans := {}
	for n: Dictionary in news:
		if _only == "" or n.k == _only:
			spans.get_or_add(VrakiDate.year(int(n.d)) / every * every, []).append(n)
	for from: int in spans:
		var held: Array = spans[from]
		var counts := _counts(held)
		var newest: bool = from == spans.keys()[0]
		add_child(Fold.make("book-latest" if newest else "book-%d" % from, Words.say("{from} to {to}", {"from": from, "to": from + every - 1}), func() -> Array: return held.map(_entry),
			counts.keys().slice(0, 5).map(func(k: String) -> Chip: return Chip.of({"icon": SIGNS.get(k, "info"), "value": str(counts[k]), "color": COLORS.get(k, Ui.INK_LIGHT)})), "", newest))


static func _counts(news: Array) -> Dictionary:
	var out := {}
	for n: Dictionary in news:
		out[n.k] = int(out.get(n.k, 0)) + 1
	return out


static func _entry(n: Dictionary) -> Control:
	var color: Color = COLORS.get(n.k, Ui.INK_LIGHT)
	var sign_ := Glyph.of(SIGNS.get(n.k, "info"), 15.0, color)
	sign_.size_flags_vertical = SIZE_SHRINK_BEGIN
	var over := VrakiDate.words(int(n.d))
	var whose := Vraki.faction(Vraki.faction_told(str(n.get("t", "")))) if n.k == "world" else {}
	if not whose.is_empty():
		over = Ui.titled(over, Words.named(whose.name))
	return Ui.row([sign_, Ui.column([Ui.text(over, 12, Ui.DIM), Ui.text(News.words(n), 14, color)], 0)], 9)


## A letter with a question and its answers. What an answer does is on chips;
## pressing one says it in the letter's own words.
static func question(e: Dictionary, answer: Callable) -> PanelContainer:
	var pieces: Array = [Ui.text(Words.of(e.title), 20, Ui.INK, "title"), Ui.text(Words.of(e.text), 15, Ui.INK)]
	for i in (e.options as Array).size():
		var o: Dictionary = e.options[i]
		var chips := Effects.of_answer(o.effects, Game.g if Game.playing() else {})
		for c: Dictionary in chips:
			c.more = c.get("more", []) + [Ui.titled(Words.of(o.label), Words.of(o.get("note", "")))]
		var both := Ui.column([Ui.button(Words.of(o.label), func() -> void: answer.call(i), Color("5a3b34"), Ui.PAPER), Chip.rows(chips)], 5)
		var room := MarginContainer.new()
		room.add_theme_constant_override("margin_top", 4)
		room.add_child(both)
		pieces.append(room)
	return Ui.paper(pieces)
