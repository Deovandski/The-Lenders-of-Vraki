class_name Face
extends Control
## Somebody's face on a screen, in a frame in the colour of their rank as an
## adventurer. Who looks how is Faces.
##
##   Face.of(all, p, 64.0)                    null when they have none
##   Face.draw_on(canvas, all, p, at, 26.0)   on something that draws itself;
##                                            false when they have none

## So many faces are kept, so the map doesn't put one together at every step.
const KEPT := 160

static var _textures := {}

var _picture: Texture2D
var _ring: Color


static func of(all: People, p: int, px: float) -> Face:
	var picture := texture(all, p)
	if picture == null:
		return null
	var f := Face.new()
	f._picture = picture
	f._ring = ring(all, p)
	f.custom_minimum_size = Vector2(px, px)
	f.size_flags_horizontal = SIZE_SHRINK_BEGIN
	f.size_flags_vertical = SIZE_SHRINK_BEGIN
	f.mouse_filter = MOUSE_FILTER_IGNORE
	f.texture_filter = TEXTURE_FILTER_NEAREST
	return f


## Words beside somebody's face, or alone when they have none.
static func beside(all: People, p: int, px: float, words: Array) -> Control:
	var column := Ui.column(words, 2)
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	var face := of(all, p, px)
	if face == null:
		return column
	var both := Ui.row([face, column], 10)
	both.size_flags_horizontal = SIZE_EXPAND_FILL
	return both


static func _rank(all: People, p: int, year: int) -> String:
	var r := Adventurers.rank_in(all, p, year)
	return Adventurers.ranks()[r].id if r >= 0 else ""


static func ring(all: People, p: int) -> Color:
	return Balls.COLORS.get(_rank(all, p, _year(all, p)), Ui.EDGE)


## Today, or their last year for somebody who is gone.
static func _year(all: People, p: int) -> int:
	return mini(VrakiDate.year(int(Game.g.day)), all.died(p) - 1)


## Their face today. null for a Sorefaries, or while the Atlas's file isn't here.
static func texture(all: People, p: int) -> Texture2D:
	if all == null or p < 0:
		return null
	var key := "%s/%d/%d" % [all.region, p, _year(all, p)]
	if _textures.has(key):
		return _textures[key]
	var look := Faces.look(all, p, _year(all, p), _rank(all, p, _year(all, p)), Adventurers.famous(all.region, p).get("face", {}))
	var out: Texture2D = null
	if not look.is_empty():
		out = ImageTexture.create_from_image(Image.create_from_data(Faces.size(), Faces.size(), false, Image.FORMAT_RGB8, Faces.paint(look)))
	while _textures.size() >= KEPT:
		_textures.erase(_textures.keys()[0])
	_textures[key] = out
	return out


static func draw_on(on: CanvasItem, all: People, p: int, at: Vector2, px: float, color: Color, strength := 1.0) -> bool:
	var picture := texture(all, p)
	if picture == null:
		return false
	var box := Rect2(at - Vector2(px, px) / 2.0, Vector2(px, px))
	on.draw_rect(box.grow(3.0), Color(Ui.NIGHT, 0.9 * strength))
	on.draw_texture_rect(picture, box, false, Color(1, 1, 1, strength))
	on.draw_rect(box.grow(1.0), Color(color, strength), false, 2.0)
	return true


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, custom_minimum_size)
	draw_texture_rect(_picture, box.grow(-2.0), false)
	draw_style_box(Ui.box(Color.TRANSPARENT, 5, _ring, 3, 0), box)
