extends Check
## The pages Settings opens are the website's own, and are there.


func _init() -> void:
	var top := ProjectSettings.globalize_path("res://").path_join("..")
	var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(top.path_join("site.config.json")))
	var links := Db.data("links")
	ok(links.site == "%s%s/" % [config.site, config.base], "links.json has the website's address: %s" % links.site)
	for id: String in ["privacy", "terms"]:
		ok(Links.page(id) == str(links.site) + id + "/", "%s opens in English" % id)
		ok(FileAccess.file_exists(top.path_join("src/pages/%s.astro" % id)), "the website has the page %s" % id)
	for l: Dictionary in Words.languages():
		ok(l.id == "en" or l.id in config.languages, "the website has %s too" % l.id)
	Words.use("ar")
	ok(Links.page("terms") == str(links.site) + "ar/terms/", "and in the player's language")
	Words.use("en")
	done("LINKS")
