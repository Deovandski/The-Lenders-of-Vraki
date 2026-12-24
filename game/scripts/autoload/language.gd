extends Node
## Which language the game is in: the one picked in Settings, or else the
## device's own once the game is mostly translated into it
## (data/languages.json), or English. The words are Words' business
## (scripts/sim/words.gd); this one remembers the choice and finds the letters.
##
## Alegreya has the letters of the Latin languages. Chinese, Japanese, Korean,
## Arabic, Thai and Hindi each have a file in assets/fonts/. In a browser that
## file isn't part of the game's download: it's fetched from fonts/, next to
## the game, when somebody picks the language (tools/web-game.ts puts it
## there).

signal changed

const FOLDER := "res://assets/fonts/"
## The languages' own names, for the list in Settings.
const NAMES := "names.ttf"


func _ready() -> void:
	# Only Words translates. Godot would also translate a label by itself, and a
	# house called "Book" has to stay one.
	get_tree().root.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	Ui.use_letters([load(FOLDER + NAMES)])
	if wanted() != Words.language and await _use(wanted()):
		changed.emit()


## The choice in Settings, or the device's language.
func wanted() -> String:
	var picked := str(Saves.settings().get("language", ""))
	if Words.about(picked).id == picked:
		return picked
	var own := Words.about(OS.get_locale_language())
	return str(own.id) if int(own.done) >= int(Db.data("languages").offer_at) else "en"


func choose(id: String) -> void:
	if id == Words.language:
		return
	if await _use(id):
		Saves.set_setting("language", id)
		changed.emit()
	else:
		Toasts.say(Words.say("The letters for this language couldn't be downloaded"), Ui.BAD)


## False when its letters can't be had: English that can be read is better than
## a language that can't.
func _use(id: String) -> bool:
	var letters: Array[Font] = []
	var file := str(Words.about(id).font)
	if file != "":
		var font: Font = load(FOLDER + file) if ResourceLoader.exists(FOLDER + file) else await _fetch(file)
		if font == null:
			return false
		letters.append(font)
	letters.append(load(FOLDER + NAMES))
	Words.use(id)
	Ui.use_letters(letters)
	return true


func _fetch(file: String) -> Font:
	if not OS.has_feature("web"):
		return null
	var ask := HTTPRequest.new()
	add_child(ask)
	var url := str(JavaScriptBridge.eval("new URL('fonts/%s', document.baseURI).href" % file, true))
	var answer: Array = [HTTPRequest.RESULT_CANT_CONNECT, 0, [], PackedByteArray()]
	if ask.request(url) == OK:
		answer = await ask.request_completed
	ask.queue_free()
	if answer[0] != HTTPRequest.RESULT_SUCCESS or answer[1] != 200:
		return null
	var font := FontFile.new()
	font.data = answer[3]
	return font
