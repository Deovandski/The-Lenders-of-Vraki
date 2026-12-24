class_name ScreenFit
extends Node
## Sizes the game's view to the window. From Sinoi the Fisherman's ScreenFit,
## without its whole-number scale: nothing here is pixel art, so the view can
## stretch by any amount and fill the screen.
##
## An upright screen is at least 360 x 640, a landscape one at least 720 x
## 400 (a computer, a Steam Deck). Screens lay themselves out with anchors and
## ask `landscape()` which of the two it is. The text size in Settings makes
## the view smaller, so everything on it is bigger.

const UPRIGHT := Vector2(360, 640)
const LANDSCAPE := Vector2(720, 400)
const TEXT_SIZES := {"normal": 1.0, "large": 1.15, "larger": 1.3}

var text_size := "normal"
var _fitted := Vector2i.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	text_size = str(Saves.settings().get("text_size", "normal"))
	get_tree().root.size_changed.connect(fit)
	fit()


## Also every frame: a browser doesn't always say when it grew back (Sinoi
## #114).
func _process(_delta: float) -> void:
	if get_tree().root.size != _fitted:
		fit()


func set_text_size(to: String) -> void:
	text_size = to
	Saves.set_setting("text_size", to)
	fit()


func fit() -> void:
	var root := get_tree().root
	_fitted = root.size
	var want := Vector2i(content_size(Vector2(_fitted), float(TEXT_SIZES.get(text_size, 1.0)), maxf(1.0, DisplayServer.screen_get_scale())))
	if root.content_scale_size != want:
		root.content_scale_size = want


static func content_size(window: Vector2, text := 1.0, density := 1.0) -> Vector2:
	if window.x < 1.0 or window.y < 1.0:
		return UPRIGHT
	var least := LANDSCAPE if window.x > window.y else UPRIGHT
	var k := minf(window.x / least.x, window.y / least.y)
	# A computer's screen is far bigger than a phone's: it shows more of the
	# world, not bigger letters. `density` is what the screen itself asks for.
	if window.x > window.y:
		k = maxf(minf(k, 1.0), minf(k * 0.8, 1.5 * density))
	return (window / (k * text)).round()


static func landscape(view: Vector2) -> bool:
	return view.x > view.y
