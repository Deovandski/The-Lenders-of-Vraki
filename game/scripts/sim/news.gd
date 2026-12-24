class_name News
extends RefCounted
## What people talk about: the house's own book of days (`g.news`), newest
## last. Kinds: office, bad, good, forway, rival, world, family.

const KEEP := 80


static func add(g: Dictionary, kind: String, text: String) -> void:
	g.news.append({"d": g.day, "k": kind, "t": text})
	while (g.news as Array).size() > KEEP:
		(g.news as Array).pop_front()
