class_name NightTown
extends Control
## The game's picture: a town at night around one bright lending office. Fair
## homes on its left, the shark's on its right, and everybody's balls roll to
## the same door. Drawn by tools/hero_art.py --menu, one frame under the other.

## Where the office's front corner stands in each picture, in its own pixels:
## the same numbers as in tools/hero_art.py, so change both.
const SHEETS := {
	"phone": {"picture": "res://assets/menu/phone.png", "size": Vector2(180, 400), "office": Vector2(90, 244)},
	"wide": {"picture": "res://assets/menu/wide.png", "size": Vector2(480, 270), "office": Vector2(326, 206)},
}
## From the office's front corner up to the top of its flag, in the picture's pixels.
const TALL := 124.0
const FRAMES := 8
const FRAME_TIME := 0.15

var _frame := 0
var _stand := Vector2.ZERO
## Kept here, because a drawing alone doesn't keep its picture loaded.
var _picture: Texture2D


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# It stands still for somebody who asked their device for less motion.
	if DisplayServer.accessibility_should_reduce_animation() == 1:
		return
	var clock := Timer.new()
	clock.wait_time = FRAME_TIME
	clock.autostart = true
	clock.timeout.connect(func() -> void:
		_frame = (_frame + 1) % FRAMES
		queue_redraw())
	add_child(clock)


## Where the office's front corner should be on the screen. The picture always
## fills the screen, so it gets as close as it can.
func stand(at: Vector2) -> void:
	_stand = at
	queue_redraw()


## How big one of the picture's pixels is on the screen.
func zoom() -> float:
	var one: Vector2 = _sheet().size
	return maxf(size.x / one.x, size.y / one.y)


func _sheet() -> Dictionary:
	return SHEETS.wide if size.x > size.y * 1.2 else SHEETS.phone


func _draw() -> void:
	var sheet := _sheet()
	var one: Vector2 = sheet.size
	var big := zoom()
	var at: Vector2 = (_stand - sheet.office * big).clamp(size - one * big, Vector2.ZERO)
	if _picture == null or _picture.resource_path != sheet.picture:
		_picture = load(sheet.picture)
	draw_texture_rect_region(_picture, Rect2(at, one * big), Rect2(Vector2(0, one.y * _frame), one))
