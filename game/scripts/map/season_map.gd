class_name SeasonMap
extends TextureRect
## The world map's picture, in the season of the day. Summer is the picture
## itself, by Mitsukiven and Feiourm. The other seasons are made from it
## (world/seasons/, from Vraki Atlas), and world/seasons/season_map.gdshader
## turns one into the next, tree by tree. No snow lies on it: only the weather
## brings snow, and on the world map the weather is signs (Skies).
##
## A season's picture is fetched when its time comes, and only the two that are
## needed stay. Until one is there, or when it can't be had, the map stays as
## it was.

const AGAIN := 15000

var _summer: Texture2D
var _turn: Texture2D
var _have := {}      # season -> its picture
var _getting := {}
var _failed := {}    # picture -> when to try again
var _look := Skies.NONE


func _init() -> void:
	_summer = load("res://world/map.webp")
	texture = _summer
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func show_day(day: int) -> void:
	_look = Skies.season(day)
	if not Skies.has_seasons():
		return
	if material == null:
		var m := ShaderMaterial.new()
		m.shader = load("res://world/seasons/season_map.gdshader")
		material = m
	for which: String in [_look.from, _look.to, "turn"]:
		_want(which)
	_put()


func _picture(which: String) -> Texture2D:
	return _summer if which == "summer" else (_turn if which == "turn" else _have.get(which))


func _want(which: String) -> void:
	if _picture(which) != null or _getting.has(which) or Time.get_ticks_msec() < int(_failed.get(which, 0)):
		return
	_getting[which] = true
	var got := await _fetch(which)
	_getting.erase(which)
	if got == null:
		_failed[which] = Time.get_ticks_msec() + AGAIN
		return
	if which == "turn":
		_turn = got
	else:
		_have[which] = got
	_put()


func _fetch(which: String) -> Texture2D:
	var file := "res://world/seasons/%s.webp" % which
	# The map itself comes first.
	await get_tree().process_frame
	if ResourceLoader.exists(file):
		return load(file)
	var bytes := await Beside.fetch(self, "seasons/%s.webp" % which)
	var i := Image.new()
	if bytes.is_empty() or i.load_webp_from_buffer(bytes) != OK:
		return null
	if which != "turn":
		i.generate_mipmaps()
	return ImageTexture.create_from_image(i)


func _put() -> void:
	var now := _picture(_look.from)
	var next := _picture(_look.to)
	if now == null:
		return
	var turning: bool = _look.from != _look.to and next != null and _turn != null
	var m := material as ShaderMaterial
	texture = now
	m.set_shader_parameter("part", _look.part if turning else 0.0)
	m.set_shader_parameter("next", next if turning else null)
	m.set_shader_parameter("turn", _turn if turning else null)
	for which: String in _have.keys():
		if not which in [_look.from, _look.to]:
			_have.erase(which)
