extends Check
## The words in other languages: that nothing is lost on the way, that the
## book of an old save still opens, and that every letter can be drawn.


func _init() -> void:
	_filling()
	_plurals()
	_numbers()
	_names()
	_book()
	_letters()
	done("WORDS")


## A translation made up on the spot: {English: its words, or a list of forms}.
static func made_up(id: String, words: Dictionary) -> Translation:
	var t := Translation.new()
	t.locale = str(Words.about(id).locale)
	t.plural_rules_override = str(Words.about(id).plural)
	for english: Variant in words:
		if english is Array:
			t.add_plural_message(english[0], PackedStringArray(words[english]))
		else:
			t.add_message(english, words[english])
	return t


func _filling() -> void:
	ok(Words.fill("{b}, then {a} and {b}", {"a": 1, "b": "{a}"}) == "{a}, then 1 and {a}", "values go where their names are, and are left alone")
	ok(Words.fill("{n} of {all}", {"n": 3.0, "all": 4}) == "3 of 4" and Words.fill("{n}", {"n": 2.5}) == "2.5", "a number out of a save is written 3, not 3.0")
	Words.use("ja")
	Words.show_translation(made_up("ja", {"An office in {town}": "{town}の事務所", "{month} {nth}, {year} {era}": "{era} {year} {month} {day}"}))
	ok(Words.say("An office in {town}", {"town": Vraki.town_name("sanbi")}) == "サンビの事務所", "a translation can put the name first")
	ok(VrakiDate.words(13) == "A.G. 700 %s 14" % Words.named("Asa"), "and write a date its own way")
	ok(Words.say("Nobody borrows here.") == "Nobody borrows here.", "what isn't translated stays in English")
	ok(Words.join(["A。", "", "B。"]) == "A。B。", "no spaces between Japanese sentences")
	Words.use("en")
	ok(Words.say("An office in {town}", {"town": Vraki.town_name("sanbi")}) == "An office in Sanbi", "back to English")


func _plurals() -> void:
	ok(VrakiDate.span(1) == "1 day" and VrakiDate.span(40) == "40 days" and VrakiDate.span(90) == "3 months" and VrakiDate.span(800) == "2 years", "how long")
	ok(VrakiDate.ahead(1) == "in 1 day" and VrakiDate.ahead(800) == "in 2 years", "and when")
	ok(Balls.words(1.0) == "1 Pearl" and Balls.words(1.5) == "1.5 Pearls" and Balls.words(0.0) == "0 Pearls" and Balls.words(170.0) == "3.4 Amethysts" and Balls.words(6e7) == "12K Sapphires", "money: %s" % Balls.words(6e7))
	Words.use("ar")
	Words.show_translation(made_up("ar", {["{n} day", "{n} days"]: ["zero", "one", "two", "{n} few", "{n} many", "{n} other"]}))
	ok([1, 2, 5, 11].map(func(n: int) -> String: return VrakiDate.span(n)) == ["one", "two", "5 few", "11 many"], "Arabic counts in six forms")
	ok(Words.right_to_left(), "and is read from the right")
	Words.use("en")


func _numbers() -> void:
	Words.use("de")
	ok(Balls.number(1234.0) == "1.234" and Balls.number(3.4) == "3,4" and Words.percent(0.055) == "5,5%", "German writes 1.234 and 3,4")
	Words.use("en")
	ok(Balls.number(1234.0) == "1,234" and Balls.number(12500.0) == "12.5K" and Words.percent(0.055) == "5.5%" and Words.percent(0.03) == "3%", "English 1,234, 12.5K and 5.5%")


func _names() -> void:
	for l: Dictionary in Words.languages():
		Words.use(l.id)
		ok(Vraki.towns().keys().all(func(id: String) -> bool: return Vraki.town_name(id) != "") and TranslationServer.get_locale() == str(l.locale), "%s: every town has a name, such as %s" % [l.id, Vraki.town_name("sanbi")])
	Words.use("en")


## Everything the game can write in the book is written once, and read again
## after a save.
func _book() -> void:
	var said: Dictionary = Db.data("news")
	var values := {"back": 900.0, "days": 10, "town": "sanbi", "region": "sanbi", "money": 170.0, "backer": "triangle-lovers", "rival": "genzo", "other": "walter", "trouble": "bard", "n": 3, "need": 4, "house": "The {n} House", "question": "drought", "answer": "drought/0", "who": "Amie Tobame", "relative": "Tess", "before": "Tess Tobame", "kept": 20.0, "year": 1015, "good": "iron", "event": "mine-shut"}
	var g := House.new_game("The {n} House", "flatland-bandit-families", 3)
	# The book keeps the last 80, so the first ones are read right away.
	var first := []
	for id: String in said.news:
		News.add(g, "good", id, values)
		first.append(News.words(g.news.back()))
	for id: String in said.steward:
		Steward._wrote(g, id, values)
	for id: String in said.warnings:
		House.warn(g, id, values)
	News.tell(g, "world", "The adventurers' rope came back. That's all that did.")
	var back := SaveFile.from_text(SaveFile.to_text(g))
	var lines: Array = first + back.news.map(News.words) + back.steward.report.map(News.steward_words)
	for w: Dictionary in back.notices:
		lines += News.warning(w)
	var empty := RegEx.create_from_string("\\{(?!n\\} House)")
	ok(lines.all(func(s: String) -> bool: return s != "" and empty.search(s) == null), "every line of the book is filled in")
	ok("The 3rd head of The {n} House took the chair, with Triangle Lovers behind the house." in lines and "Contracts over 3.4 Amethysts are gone." in " ".join(lines), "with names, numbers and money")
	ok("The wells are low: \"Stop the clock on their debts\". It was the careful answer." in lines, "and what the steward answered")
	Words.use("ja")
	var old: Dictionary = back.news.filter(func(e: Dictionary) -> bool: return e.get("id", "") == "rival-ruined").front()
	ok(Vraki.town_name("sanbi") in News.words(old) and Vraki.town_name("sanbi") != "Sanbi", "an old line is told in the language of today")
	Words.use("en")


## Every letter a translation uses is in Alegreya or in the language's own font.
## The names from HusbandOutWorld aren't looked at here: a new one there must
## not stop a build here. tools/game-i18n.ts --check warns about those.
func _letters() -> void:
	for l: Dictionary in Words.languages():
		var fonts: Array = [load("res://assets/fonts/AlegreyaSans-Medium.ttf")]
		if l.font != "":
			fonts.append(load("res://assets/fonts/" + str(l.font)))
		var text := str(l.name)
		if ResourceLoader.exists(Words.FILE % l.id):
			var t: Translation = load(Words.FILE % l.id)
			text += "".join(t.get_translated_message_list())
		var missing := {}
		for i in text.length():
			var c := text.unicode_at(i)
			if c > 32 and not c in [0x200B, 0x200C, 0x200D, 0x200E, 0x200F, 0x2066, 0x2067, 0x2068, 0x2069] and not fonts.any(func(f: Font) -> bool: return f.has_char(c)):
				missing[text[i]] = true
		ok(missing.is_empty(), "%s: every letter has a font%s" % [l.id, "" if missing.is_empty() else ", except %s (python3 tools/game_fonts.py)" % "".join(missing.keys())])
	var names: Font = load("res://assets/fonts/names.ttf")
	var sans: Font = load("res://assets/fonts/AlegreyaSans-Bold.ttf")
	ok(Words.languages().all(func(l: Dictionary) -> bool: return Array(str(l.name).split("")).all(func(c: String) -> bool: return c == " " or names.has_char(c.unicode_at(0)) or sans.has_char(c.unicode_at(0)))), "and so does every language's own name")
