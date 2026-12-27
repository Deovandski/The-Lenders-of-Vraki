class_name Beside
extends RefCounted
## Files that lie next to the game on its website and aren't part of its first
## download, because most players need only a few of them: the letters of some
## languages (fonts/), the towns' pictures (towns/), the map's other seasons
## (seasons/) and the people of a region (people/). tools/web-game.ts puts them there. Everywhere else they're in the game itself.


## Empty when it can't be had. `on` is a node that stays around until then.
static func fetch(on: Node, path: String) -> PackedByteArray:
	if not OS.has_feature("web"):
		return PackedByteArray()
	var ask := HTTPRequest.new()
	on.add_child(ask)
	var url := str(JavaScriptBridge.eval("new URL('%s', document.baseURI).href" % path, true))
	var answer: Array = [HTTPRequest.RESULT_CANT_CONNECT, 0, [], PackedByteArray()]
	if ask.request(url) == OK:
		answer = await ask.request_completed
	ask.queue_free()
	return answer[3] if answer[0] == HTTPRequest.RESULT_SUCCESS and answer[1] == 200 else PackedByteArray()
