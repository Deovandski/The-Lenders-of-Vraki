class_name Words
extends RefCounted
## Every word the game shows goes through here, so it can be shown in another
## language. English is written where it's used; the translations are in
## i18n/<language>.po (tools/game-i18n.ts collects the English and keeps them).
##
##   Words.say("An office in {town}", {"town": Vraki.town_name(id)})
##   Words.count("{n} loan", "{n} loans", n)     by how many there are
##   Words.of(event.title)                       words from a data file
##   Words.named(town.name)                      a name from the World Lore
##
## - say() and count() take the English itself, never a variable: that's how
##   the tool finds it. It stops the build when it can't.
## - Whole sentences only. Other languages order words another way, so never
##   build one from pieces, and never make a plural by adding an s. Two whole
##   sentences are put together with join().
## - A comment "# i18n: …" right above a line is a note to the translator.

const FILE := "res://i18n/%s.po"

static var language := "en"
static var _names := {}
static var _translation: Translation = null
static var _slot := RegEx.create_from_string("\\{(\\w+)\\}")


static func say(english: String, values := {}) -> String:
	return fill(str(TranslationServer.translate(english)), values)


## `n` picks the form; {n} is that number unless `values` writes it another
## way ("12.5K").
static func count(one: String, many: String, n: float, values := {}) -> String:
	return count_of(one, many, n, values)


## The same for words out of a data file.
static func count_of(one: String, many: String, n: float, values := {}) -> String:
	# Between two whole numbers, the one above: 1.5 is "1.5 Pearls".
	var form := int(minf(ceilf(absf(n)), 1e9))
	return fill(str(TranslationServer.translate_plural(one, many, form)), values if values.has("n") else values.merged({"n": n}))


## Words out of a data file or an old save. The tool collects the data files'.
static func of(english: Variant, values := {}) -> String:
	return say(str(english), values) if str(english) != "" else ""


## A town, a region, a faction, a month: spelled as HusbandOutWorld's own
## glossary spells it (world/names.json), or else as the game's translation.
static func named(english: Variant) -> String:
	return str(_names[str(english)]) if _names.has(str(english)) else of(english)


## Puts the values where their {names} are, wherever a language has them.
static func fill(text: String, values: Dictionary) -> String:
	if values.is_empty():
		return text
	var out := ""
	var at := 0
	for m in _slot.search_all(text):
		out += text.substr(at, m.get_start() - at)
		out += _plain(values[m.get_string(1)]) if values.has(m.get_string(1)) else m.get_string()
		at = m.get_end()
	return out + text.substr(at)


## A number read back from a save is a float: 3, not 3.0.
static func _plain(v: Variant) -> String:
	return str(int(v)) if typeof(v) == TYPE_FLOAT and v == floorf(v) and absf(v) < 1e15 else str(v)


## Whole sentences, one after another. Empty ones are left out.
static func join(sentences: Array) -> String:
	return str(about(language).gap).join(sentences.filter(func(s: String) -> bool: return s != ""))


# ---------------------------------------------------------------- numbers

## A number written the English way, "1,234" or "3.4", in this language's.
static func number(english: String) -> String:
	var l := about(language)
	if l.decimal == "." and l.thousands == ",":
		return english
	return english.replace(",", "\t").replace(".", str(l.decimal)).replace("\t", str(l.thousands))


## "3%", "5.5%".
static func percent(share: float) -> String:
	var n := snappedf(share * 100.0, 0.1)
	return say("{n}%", {"n": "%d" % roundi(n) if is_equal_approx(n, roundf(n)) else number("%.1f" % n)})


# ---------------------------------------------------------------- the languages

static func languages() -> Array:
	return Db.data("languages").get("languages", [])


static func about(id: String) -> Dictionary:
	for l: Dictionary in languages():
		if l.id == id:
			return l
	return languages()[0]


## Shows the game in a language from now on. What isn't translated stays in
## English.
static func use(id: String) -> void:
	var l := about(id)
	language = l.id
	_names = Db.world("names").get(language, {}) if language != "en" else {}
	show_translation(load(FILE % language) if ResourceLoader.exists(FILE % language) else null)
	TranslationServer.set_locale(l.locale)


## The tests put a made-up one here.
static func show_translation(t: Translation) -> void:
	if _translation != null:
		TranslationServer.remove_translation(_translation)
	_translation = t
	if t != null:
		TranslationServer.add_translation(t)


static func right_to_left() -> bool:
	return TextServerManager.get_primary_interface().is_locale_right_to_left(str(about(language).locale))
