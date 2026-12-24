class_name BookSheet
extends Sheet
## The house's book of days: the question of the year, and what people talk
## about.

const COLORS := {"bad": Ui.BAD, "good": Ui.GOOD, "forway": Ui.GOLD, "rival": Color("c08be0"), "world": Ui.PAPER, "family": Ui.INK_LIGHT, "office": Ui.INK_LIGHT}


func shape() -> Variant:
	var news: Array = Game.g.news
	return [Game.g.yearly, news.size(), news[-1] if not news.is_empty() else {}]


func build() -> void:
	add_child(Ui.title(Words.say("The book"), 24))
	var e := Choices.yearly(Game.g)
	if e.is_empty():
		add_child(Ui.text(Words.say("At every gathering, in Paulin, there's a small question for the house. It waits here until the next one."), 13, Ui.DIM))
	else:
		add_child(question(e, func(i: int) -> void:
			Sound.play("answer")
			Game.act(func() -> void: Choices.answer_yearly(Game.g, i))))
	var news: Array = (Game.g.news as Array).slice(-60)
	news.reverse()
	for n: Dictionary in news:
		add_child(Ui.column([Ui.text(VrakiDate.words(int(n.d)), 12, Ui.DIM), Ui.text(News.words(n), 14, COLORS.get(n.k, Ui.INK_LIGHT))], 0))


## A letter with a question and its answers.
static func question(e: Dictionary, answer: Callable) -> PanelContainer:
	var pieces: Array = [Ui.text(Words.of(e.title), 20, Ui.INK, "title"), Ui.text(Words.of(e.text), 15, Ui.INK)]
	for i in (e.options as Array).size():
		var o: Dictionary = e.options[i]
		var b := Ui.button(Words.of(o.label), func() -> void: answer.call(i), Color("5a3b34"), Ui.PAPER)
		pieces.append(b)
		if o.get("note", "") != "":
			pieces.append(Ui.text(Words.of(o.note), 13, Color("6b5147")))
	return Ui.paper(pieces)
