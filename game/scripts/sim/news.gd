class_name News
extends RefCounted
## What people talk about: the house's own book of days (`g.news`), newest
## last. Kinds: office, bad, good, forway, rival, world, family.
##
## A save never keeps a finished sentence, only what it's about: an id of
## data/news.json and its values ({"id": "raid", "v": {"town": "sanbi"}}), or
## the English of a data file ({"t": …}), which is translated when it's shown.
## Saves from before version 2 have finished sentences in "t".

const KEEP := 80


static func add(g: Dictionary, kind: String, id: String, values := {}) -> void:
	_keep(g, {"d": g.day, "k": kind, "id": id, "v": values})


## Something a data file has the words for.
static func tell(g: Dictionary, kind: String, english: String) -> void:
	_keep(g, {"d": g.day, "k": kind, "t": english})


static func _keep(g: Dictionary, entry: Dictionary) -> void:
	g.news.append(entry)
	while (g.news as Array).size() > KEEP:
		(g.news as Array).pop_front()


# ---------------------------------------------------------------- in words

static func words(entry: Dictionary) -> String:
	return _written("news", entry)


## A line of the steward's report.
static func steward_words(entry: Dictionary) -> String:
	return _written("steward", entry)


## A warning: [title, text].
static func warning(notice: Dictionary) -> Array:
	if not notice.has("id"):
		return [Words.of(notice.title), Words.of(notice.text)]
	var said: Dictionary = Db.data("news").warnings.get(notice.id, {"title": "", "text": ""})
	return [Words.of(said.title), Words.of(said.text, _values(notice.get("v", {})))]


static func _written(where: String, entry: Dictionary) -> String:
	if not entry.has("id"):
		return Words.of(entry.get("t", ""))
	var said: Variant = Db.data("news")[where].get(entry.id, "")
	var values := _values(entry.get("v", {}))
	if said is Dictionary:
		return Words.count_of(said.one, said.many, float(values.n), values)
	return Words.of(said, values)


## What the save keeps, as it's shown: ids become names, Pearls become balls.
static func _values(kept: Dictionary) -> Dictionary:
	var out := {}
	for key: String in kept:
		var v: Variant = kept[key]
		match key:
			"town":
				out[key] = Vraki.town_name(str(v))
			"region":
				out[key] = Vraki.region_name(str(v))
			"money", "kept", "back":
				out[key] = Balls.words(float(v))
			"backer":
				out[key] = Backers.name_of(str(v))
			"rival", "other":
				out[key] = Rivals.name_of(str(v))
			"good":
				out[key] = Market.name_of(str(v))
			"event":
				out[key] = Words.of(Market.event(str(v)).get("name", ""))
			"trouble":
				out[key] = Words.of(Rivals.trouble(str(v)).get("name", ""))
			"question":
				out[key] = Words.of(Choices.event("councils", str(v)).get("title", ""))
			"answer":   # "drought/0"
				var options: Array = Choices.event("councils", str(v).get_slice("/", 0)).get("options", [])
				var i := int(str(v).get_slice("/", 1))
				out[key] = Words.of(options[i].label) if i < options.size() else ""
			"n":
				out.n = int(v)
				out.nth = VrakiDate.ordinal(int(v))
			_:
				out[key] = v
	return out
