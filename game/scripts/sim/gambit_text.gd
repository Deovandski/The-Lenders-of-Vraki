class_name GambitText
extends RefCounted
## A list of gambits as text, to give to somebody else, and back (white paper
## 25). It's made of the ids of data/gambits.json, so it reads the same in every
## language, and a person can read it too:
##
##   VRAKI-GAMBITS-1 squeeze / debt-over 16 fair / always shark off / end
##
## The strategy it belongs to, then each gambit from the top: what it looks at,
## its number, what it does, and "off" when it's switched off. The "end" shows
## that nothing was lost on the way. What stands around it, such as the rest of
## a message, doesn't matter, and neither do line breaks and capitals.
##
## Whoever pastes one didn't write it, so nothing in it is trusted: only ids this
## version knows come out, with numbers inside their limits.

const VERSION := 1
const HEAD := "VRAKI-GAMBITS-"
## No list is anywhere near this long.
const MOST := 20000


static func write(way: String, list: Array) -> String:
	var parts: Array = [HEAD + "%d %s" % [VERSION, way]]
	for r: Dictionary in list:
		var one: Array = [r["if"]]
		if Gambits.condition(r).has("n"):
			one.append(str(Gambits.number(r)))
		one.append(r["do"])
		if r.get("off", false):
			one.append("off")
		parts.append(" ".join(one))
	parts.append("end")
	return " / ".join(parts)


## What a text holds:
##   wrong  "" when it can be used. Otherwise "none" (there are no gambits in
##          it), "cut" (the end is missing) or "newer" (from a later version)
##   way    the strategy
##   list   its gambits
##   left   how many this version doesn't know, or has no room for
static func read(text: String) -> Dictionary:
	var out := {"wrong": "none", "way": "", "list": [], "left": 0}
	var found := RegEx.create_from_string("(?i)" + HEAD + "(\\d+)\\s").search(text)
	if found == null:
		return out
	if found.get_string(1) != str(VERSION):
		out.wrong = "newer"
		return out
	var body := RegEx.create_from_string("(?is)^(.*?)/\\s*end\\b").search(text.substr(found.get_end()).left(MOST))
	if body == null:
		out.wrong = "cut"
		return out
	var parts := body.get_string(1).to_lower().split("/", false)
	var ways := Gambits.ways().map(func(w: Dictionary) -> String: return w.id)
	out.way = parts[0].strip_edges() if not parts.is_empty() else ""
	if not out.way in ways:
		out.way = ways[0]   # a strategy of a later version: its gambits still work
	for part in parts.slice(1):
		var r := _gambit(part)
		if r.is_empty() or out.list.size() >= int(Gambits.rules().slots):
			out.left += 1
		else:
			out.list.append(r)
	if not out.list.is_empty():
		out.wrong = ""
	return out


## One gambit, or {} when this version doesn't know it.
static func _gambit(text: String) -> Dictionary:
	var words := Array(RegEx.create_from_string("\\S+").search_all(text)).map(func(m: RegExMatch) -> String: return m.get_string())
	var off: bool = not words.is_empty() and words[-1] == "off"
	if off:
		words.pop_back()
	if words.size() < 2 or words.size() > 3 or not Gambits.rules()["if"].has(words[0]) or not Gambits.rules()["do"].has(words[-1]):
		return {}
	var r := Gambits.make(words[0], words[-1])
	if not Gambits.fits_kind(words[0], Gambits.kind(r)) or r.has("n") != (words.size() == 3):
		return {}
	if r.has("n"):
		if not (words[1] as String).is_valid_int() or (words[1] as String).length() > 6:
			return {}
		var c := Gambits.condition(r)
		r.n = clampi(int(c.least) + roundi((int(words[1]) - int(c.least)) / float(c.step)) * int(c.step), int(c.least), int(c.most))
	if off:
		r.off = true
	return r
