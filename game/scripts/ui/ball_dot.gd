class_name BallDot
extends Control
## One ball of the currency, drawn in its colour.

var pearls := 0.0:
	set(v):
		pearls = v
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	paint(self, size / 2.0, minf(size.x, size.y) / 2.0 - 1.0, Balls.color(pearls))


static func paint(on: CanvasItem, at: Vector2, r: float, color: Color) -> void:
	on.draw_circle(at, r, color.darkened(0.35), true, -1.0, true)
	on.draw_circle(at - Vector2(0, r * 0.08), r * 0.88, color, true, -1.0, true)
	on.draw_circle(at - Vector2(r * 0.3, r * 0.38), r * 0.26, Color(1, 1, 1, 0.75), true, -1.0, true)
