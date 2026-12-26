class_name Achievements
extends RefCounted
## Which achievements (data/achievements.json) a game has earned. They're
## kept on the device by Saves, across every game.


static func all() -> Array:
	return Db.data("achievements").get("achievements", [])


static func earned(g: Dictionary) -> Array:
	return all().filter(func(a: Dictionary) -> bool: return _has(g, a.when)).map(func(a: Dictionary) -> String: return a.id)


static func _has(g: Dictionary, w: Dictionary) -> bool:
	if w.has("stat"):
		return float(g.stats.get(w.stat, 0)) >= float(w.at)
	if w.has("money"):
		return Vault.all(g) >= float(w.money)
	if w.has("stored"):
		return Vault.stored(g) >= float(w.stored)
	if w.has("courts"):
		return Influence.COURTS.filter(func(id: String) -> bool: return Influence.of(g, id) >= float(w.at)).size() >= int(w.courts)
	if w.has("towns"):
		return (g.towns as Dictionary).size() >= int(w.towns)
	if w.has("regions"):
		return Vraki.regions().filter(func(r: Dictionary) -> bool: return Forway.offices_in(g, r.id) > 0).size() >= int(w.regions)
	if w.has("every_town"):
		return (g.towns as Dictionary).size() >= Vraki.lending_towns().size()
	if w.has("generation"):
		return int(g.generation) >= int(w.generation)
	if w.has("year"):
		return VrakiDate.year(int(g.day)) >= int(w.year)
	return w.has("ending") and g.ending == w.ending
