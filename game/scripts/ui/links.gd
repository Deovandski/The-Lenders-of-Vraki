class_name Links
extends RefCounted
## The website's pages that the game opens in the browser (data/links.json).


## A page's address, in the player's language. The website has every page in
## every language the game has.
static func page(id: String) -> String:
	var links := Db.data("links")
	return str(links.site) + ("" if Words.language == "en" else Words.language + "/") + str(links[id])
