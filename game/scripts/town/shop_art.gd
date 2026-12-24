class_name ShopArt
extends RefCounted
## The town's buildings, drawn in code: isometric boxes with a roof, a door
## and windows. Placeholder art until Deovandski says what a town looks like;
## everything about it is in this file.

const WOOD := Color("7a5638")


## Colours of a place: the land, its trees and its houses, by the zone it's in.
static func palette(town: Dictionary) -> Dictionary:
	var zone := str(town.zone)
	var region := str(town.region)
	var p := {"land": Color("7d9b52"), "land_far": Color("5f8044"), "tree": Color("3f7038"), "wall": Color("ead9b8"), "roof": Color("a4553a"), "road": Color("cbb58a"), "water": Color("4f86c6"), "plants": "pine"}
	if zone.begins_with("gandew") or zone.begins_with("flatland"):
		p.merge({"land": Color("e2b872"), "land_far": Color("cc9d5b"), "tree": Color("8c9a4e"), "wall": Color("f0ddb6"), "roof": Color("8c4f2e"), "road": Color("f1d9a4"), "plants": "scrub"}, true)
	elif region == "tolerideme":
		p.merge({"land": Color("93a869"), "land_far": Color("7c9058"), "tree": Color("d0498f"), "wall": Color("f2dfd6"), "roof": Color("9f3b45"), "road": Color("d5c2a0"), "plants": "round"}, true)
	elif zone.begins_with("fuhrair") or zone.begins_with("nari"):
		p.merge({"land": Color("9b9590"), "land_far": Color("7d7774"), "tree": Color("5c7257"), "wall": Color("dcd6cf"), "roof": Color("8a3b36"), "road": Color("bdb4a8")}, true)
	elif zone.contains("swamp") or zone == "endless-forest":
		p.merge({"land": Color("6d8f68"), "land_far": Color("55775a"), "tree": Color("35644a"), "wall": Color("d9cfae"), "roof": Color("76553d"), "road": Color("b3a77f")}, true)
	elif region == "sanbi":
		p.merge({"roof": Color("49629c"), "wall": Color("e6e2d6")}, true)
	return p


static func _quad(on: CanvasItem, a: Vector2, b: Vector2, c: Vector2, d: Vector2, color: Color) -> void:
	on.draw_colored_polygon(PackedVector2Array([a, b, c, d]), color)


## A box of half-width `w` standing on `at` (its front corner is `w`/2 below),
## `h` high, with a pointed roof.
static func house(on: CanvasItem, at: Vector2, w: float, h: float, wall: Color, roof: Color) -> void:
	var left := at + Vector2(-w, 0)
	var right := at + Vector2(w, 0)
	var front := at + Vector2(0, w * 0.5)
	var up := Vector2(0, -h)
	_quad(on, left, front, front + up, left + up, wall.darkened(0.12))
	_quad(on, front, right, right + up, front + up, wall.darkened(0.3))
	var o := w * 0.16
	var tip := at + up + Vector2(0, -w * 0.62)
	var l := left + up + Vector2(-o, 0)
	var r := right + up + Vector2(o, 0)
	var f := front + up + Vector2(0, o)
	on.draw_colored_polygon(PackedVector2Array([l, f, tip]), roof)
	on.draw_colored_polygon(PackedVector2Array([f, r, tip]), roof.darkened(0.25))


static func shadow(on: CanvasItem, at: Vector2, w: float) -> void:
	on.draw_colored_polygon(PackedVector2Array([at + Vector2(-w * 1.25, 1), at + Vector2(0, w * 0.68), at + Vector2(w * 1.35, 1), at + Vector2(w * 0.2, -w * 0.55)]), Color(0, 0, 0, 0.16))


## A point on the left (0) or right (1) wall: `u` along it, `v` up it.
static func _on_wall(at: Vector2, w: float, h: float, side: int, u: float, v: float) -> Vector2:
	var a := at + Vector2(-w, 0) if side == 0 else at + Vector2(0, w * 0.5)
	var b := at + Vector2(0, w * 0.5) if side == 0 else at + Vector2(w, 0)
	return a.lerp(b, u) + Vector2(0, -h * v)


static func pane(on: CanvasItem, at: Vector2, w: float, h: float, side: int, u: Vector2, v: Vector2, color: Color) -> void:
	_quad(on, _on_wall(at, w, h, side, u.x, v.x), _on_wall(at, w, h, side, u.y, v.x), _on_wall(at, w, h, side, u.y, v.y), _on_wall(at, w, h, side, u.x, v.y), color)


## A borrower's shop. `floors` 1 to 3, `worn` 0 to 1 (how deep the town is in
## debt), `state` as in Lending.
static func shop(on: CanvasItem, at: Vector2, floors: int, worn: float, state: String, p: Dictionary, seed_: int) -> void:
	var w := 19.0
	var h := 15.0 + 12.0 * (floors - 1)
	var wall: Color = p.wall
	var roof: Color = (p.roof as Color).lightened(0.06 * (seed_ % 3))
	var closed := state == "shut"
	if closed:
		wall = Color("8f8579")
		roof = Color("5b5250")
	elif state == "rival":
		roof = Color("6b3a86")
	wall = wall.lerp(Color("8f8579"), worn * 0.55)
	shadow(on, at, w)
	house(on, at, w, h, wall, roof)
	var light := Color("ffd978") if state in ["out", "ready"] else Color("5a5266")
	var floor_h := 1.0 / floors
	for f in floors:
		if f > 0:
			pane(on, at, w, h, 0, Vector2(0.2, 0.42), Vector2(f * floor_h + 0.25 * floor_h, f * floor_h + 0.75 * floor_h), light)
			pane(on, at, w, h, 0, Vector2(0.58, 0.8), Vector2(f * floor_h + 0.25 * floor_h, f * floor_h + 0.75 * floor_h), light)
		pane(on, at, w, h, 1, Vector2(0.2, 0.45), Vector2(f * floor_h + 0.3 * floor_h, f * floor_h + 0.75 * floor_h), light.darkened(0.12))
		pane(on, at, w, h, 1, Vector2(0.58, 0.82), Vector2(f * floor_h + 0.3 * floor_h, f * floor_h + 0.75 * floor_h), light.darkened(0.12))
	pane(on, at, w, h, 0, Vector2(0.36, 0.66), Vector2(0.0, 0.72 * floor_h), WOOD.darkened(0.2))
	if closed:
		for side in 2:
			on.draw_line(_on_wall(at, w, h, side, 0.15, 0.15), _on_wall(at, w, h, side, 0.85, 0.7), WOOD.lightened(0.2), 3.0, true)
			on.draw_line(_on_wall(at, w, h, side, 0.15, 0.7), _on_wall(at, w, h, side, 0.85, 0.15), WOOD.lightened(0.1), 3.0, true)
	else:
		# The awning over the door.
		var a := _on_wall(at, w, h, 0, 0.18, 0.8 * floor_h)
		var b := _on_wall(at, w, h, 0, 0.86, 0.8 * floor_h)
		_quad(on, a, b, b + Vector2(-4, 5), a + Vector2(-4, 5), roof.lightened(0.25))


## Your own office. The better it is, the taller.
static func office(on: CanvasItem, at: Vector2, level: int, flag: Color, t: float) -> void:
	var floors := 1 + mini(4, level / 10)
	var w := 24.0 + minf(4.0, level * 0.2)
	var h := 20.0 + 12.0 * (floors - 1)
	shadow(on, at, w)
	house(on, at, w, h, Color("f7ecd6"), Color("3a2c4a"))
	for f in floors:
		for u in [0.14, 0.62]:
			pane(on, at, w, h, 0, Vector2(u, u + 0.24), Vector2((f + 0.35) / floors, (f + 0.78) / floors), Color("ffd978"))
			pane(on, at, w, h, 1, Vector2(u, u + 0.24), Vector2((f + 0.35) / floors, (f + 0.78) / floors), Color("e9bd5c"))
	pane(on, at, w, h, 0, Vector2(0.41, 0.59), Vector2(0.0, 0.62 / floors), Color("6d2f2c"))
	on.draw_line(at + Vector2(-w, -h), at + Vector2(0, w * 0.5 - h), Ui.GOLD, 2.0, true)
	on.draw_line(at + Vector2(0, w * 0.5 - h), at + Vector2(w, -h), Ui.GOLD.darkened(0.2), 2.0, true)
	var top := at + Vector2(0, -h - w * 0.62)
	on.draw_line(top, top + Vector2(0, -16), Color("4a3b36"), 2.0, true)
	var wave := sin(t * 3.0) * 1.5
	on.draw_colored_polygon(PackedVector2Array([top + Vector2(0, -16), top + Vector2(14, -13 + wave), top + Vector2(0, -8)]), flag)


static func lot(on: CanvasItem, at: Vector2) -> void:
	var w := 17.0
	var line := PackedVector2Array([at + Vector2(-w, 0), at + Vector2(0, w * 0.5), at + Vector2(w, 0), at + Vector2(0, -w * 0.5), at + Vector2(-w, 0)])
	on.draw_colored_polygon(line.slice(0, 4), Color(0, 0, 0, 0.10))
	on.draw_polyline(line, Color(1, 1, 1, 0.35), 1.2, true)


static func tree(on: CanvasItem, at: Vector2, size: float, p: Dictionary) -> void:
	var c: Color = p.tree
	match str(p.plants):
		"pine":
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(-size * 0.5, 0), at + Vector2(0, -size * 1.5), at + Vector2(0, size * 0.15)]), c.lightened(0.12))
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(0, size * 0.15), at + Vector2(0, -size * 1.5), at + Vector2(size * 0.5, 0)]), c.darkened(0.15))
		"round":
			on.draw_line(at, at + Vector2(0, -size * 0.7), WOOD, 2.0, true)
			on.draw_circle(at + Vector2(0, -size), size * 0.55, c.darkened(0.12), true, -1.0, true)
			on.draw_circle(at + Vector2(-size * 0.14, -size * 1.12), size * 0.38, c.lightened(0.14), true, -1.0, true)
		_:
			on.draw_circle(at + Vector2(0, -size * 0.2), size * 0.3, c, true, -1.0, true)
			on.draw_circle(at + Vector2(size * 0.3, -size * 0.12), size * 0.2, c.darkened(0.15), true, -1.0, true)
