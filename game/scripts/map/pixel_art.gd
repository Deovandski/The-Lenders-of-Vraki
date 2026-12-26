class_name PixelArt
extends RefCounted
## The office and the shops as they stand on a town's pixel picture (the map's
## closest zooms). Drawn in code, one dot at a time, after the houses Vraki
## Atlas draws in those pictures (`hall` in its src/atlas/pixel/sprites.ts), so
## they look like they belong there. Placeholder art until
## Deovandski says what a shop looks like.
##
## Each is a small picture whose foot is in the middle of its bottom row.

const EDGE := Color("fffbea")
const DARK := Color("3f2832")
const PLANK := Color("b86f50")
const LIT := Color("ffd978")
const UNLIT := Color("41587a")
## Roof, its shade and its light: the ordinary shops, by turns.
const ROOFS := [["be4a2f", "733e39", "f77622"], ["3e8948", "265c42", "63c74d"], ["3a77b8", "124e89", "5b9bd8"], ["e8b84a", "a5714c", "fee08a"]]
const RIVAL := ["6b3a86", "3f2057", "a56fc8"]
const SHUT := ["5b5250", "3b3534", "77706c"]
const OFFICE := ["3a2c4a", "221a2e", "f2c14e"]

static var _made := {}


## A borrower's shop. `floors` 1 to 3, `state` as in Lending, `worn` 0
## to 1 (how deep the town is in debt).
static func shop(floors: int, worn: float, state: String, turn: int) -> Texture2D:
	var tired := roundi(worn * 2.0)
	var roof: Array = SHUT if state == "shut" else RIVAL if state == "rival" else ROOFS[posmod(turn, ROOFS.size())]
	var lit := state in ["out", "ready"]
	return _once([floors, tired, state == "shut", roof[0], lit], func() -> Image:
		var wall := Color("8f8579") if state == "shut" else Color("fff6dc").lerp(Color("a89c8c"), tired * 0.4)
		var i := _hall(11, floors, roof, wall, LIT if lit else UNLIT)
		if state == "shut":
			var h := i.get_height()
			for x in 9:
				for y: int in [h - 2 - x / 2, h - 6 + x / 2]:
					i.set_pixel(4 + x, y, PLANK)
		return i)


## The player's own office: a gold line on the roof, taller as it gets better.
static func office(level: int) -> Texture2D:
	var floors := 1 + mini(4, level / 10)
	return _once(["office", floors], func() -> Image: return _hall(15, floors + 1, OFFICE, Color("f7ecd6"), LIT))


## Where nobody borrows yet.
static func lot() -> Texture2D:
	return _once(["lot"], func() -> Image:
		var i := Image.create_empty(13, 7, false, Image.FORMAT_RGBA8)
		i.fill_rect(Rect2i(0, 0, 13, 7), Color(DARK, 0.3))
		for x in range(0, 13, 2):
			for y in [0, 6]:
				i.set_pixel(x, y, Color("ead4aa"))
		for y in range(0, 7, 2):
			for x in [0, 12]:
				i.set_pixel(x, y, Color("ead4aa"))
		return i)


## Draws one with its foot at `foot`, `dot` screen pixels for each of its own.
static func put(on: CanvasItem, what: Texture2D, foot: Vector2, dot: float, alpha := 1.0) -> void:
	var size := what.get_size() * dot
	on.draw_texture_rect(what, Rect2(foot - Vector2(size.x / 2.0, size.y), size), false, Color(1, 1, 1, alpha))


static func _once(key: Array, make: Callable) -> Texture2D:
	var name_ := str(key)
	if not _made.has(name_):
		_made[name_] = ImageTexture.create_from_image(make.call() if name_ == str(["lot"]) else _edged(make.call()))
	return _made[name_]


## A light line around it, so what's the player's stands out from the town.
static func _edged(i: Image) -> Image:
	var out := i.duplicate() as Image
	for y in i.get_height():
		for x in i.get_width():
			if i.get_pixel(x, y).a > 0.9:
				continue
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var n := Vector2i(x, y) + d
				if Rect2i(Vector2i.ZERO, i.get_size()).has_point(n) and i.get_pixelv(n).a > 0.9:
					out.set_pixel(x, y, EDGE)
	return out


static func _hall(w: int, floors: int, roof: Array, wall: Color, window: Color) -> Image:
	var up := 5 * floors + 1
	var i := Image.create_empty(w + 6, up + 9, false, Image.FORMAT_RGBA8)
	var l := 3
	var r := l + w - 1
	var foot := i.get_height() - 2
	var top := foot - up
	i.fill_rect(Rect2i(l, foot, w + 2, 2), Color(0, 0, 0, 0.3))
	i.fill_rect(Rect2i(l, top + 1, w, up), wall)
	i.fill_rect(Rect2i(r - 1, top + 1, 2, up), wall.darkened(0.28))
	for j in 6:
		i.fill_rect(Rect2i(l - 2 + j / 2, top - j, w + 4 - (j / 2) * 2, 1), Color(roof[1] if j == 0 else roof[0]))
	i.fill_rect(Rect2i(l + 1, top - 6, w - 2, 1), Color(roof[2]))
	for x in range(l, r, 3):
		i.set_pixel(x, top - 3, Color(roof[1]))
	i.fill_rect(Rect2i(l - 2, top + 1, w + 4, 1), DARK)
	var middle := l + w / 2
	for f in floors:
		for x in range(l + 1, r - 2, 3):
			if f > 0 or absi(x - middle) > 2:
				i.fill_rect(Rect2i(x, foot - 3 - 5 * f, 2, 2), window)
	i.fill_rect(Rect2i(middle - 1, foot - 3, 3, 4), DARK)
	return i
