class_name TitleScreen
extends Control
## The first screen: go on, start a house, open a save.

var _backer := ""
var _name := "The Lenders"
var _box := VBoxContainer.new()
var _scroll: ScrollContainer
var _picking := false


func _ready() -> void:
	theme = Ui.theme()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var picture := TextureRect.new()
	picture.texture = load("res://world/map.webp")
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(picture)
	var dark := ColorRect.new()
	dark.color = Color(Ui.NIGHT, 0.72)
	dark.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(dark)
	_box.size_flags_horizontal = SIZE_EXPAND_FILL
	_box.size_flags_vertical = SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", 10)
	_scroll = Ui.scroll(_box)
	add_child(_scroll)
	resized.connect(_fit)
	_fit()
	_build()


func _fit() -> void:
	var w := minf(460.0, size.x - 32.0)
	_scroll.position = Vector2((size.x - w) / 2.0, 12.0)
	_scroll.size = Vector2(w, size.y - 24.0)


func _build() -> void:
	Ui.empty(_box)
	if _picking:
		_pick()
		return
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	var name_ := Ui.text("The Lenders of Vraki", 40, Ui.PAPER, "title")
	name_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(name_)
	var line := Ui.text("Seven centuries. Everybody owes you something.", 16, Ui.GOLD)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(line)
	var room := Control.new()
	room.custom_minimum_size.y = 18
	_box.add_child(room)
	var running := Saves.load_now()
	if not running.is_empty():
		_box.add_child(Ui.main_button("Go on\n%s, %s" % [running.name, VrakiDate.words(int(running.day))], func() -> void: Game.open_save(running, true)))
		_box.add_child(Ui.button("Start a new house", _start))
	else:
		_box.add_child(Ui.main_button("Start a house", _start))
	_box.add_child(Ui.button("Open a save", func() -> void: Menus.saves(self)))
	_box.add_child(Ui.row([Ui.button("Achievements", func() -> void: Menus.medals(self)), Ui.button("Settings", func() -> void: Menus.settings(self))]))
	var credit := Ui.text("From Deovandski's #HusbandOutWorld world. An early version: the numbers, the town pictures and the words are still being settled.", 12, Ui.DIM)
	credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(credit)


func _start() -> void:
	_picking = true
	_build()
	_scroll.scroll_vertical = 0


func _pick() -> void:
	_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	_box.add_child(Ui.title("A new house", 26))
	_box.add_child(Ui.text("You run a guild that lends money. It's the year %d. Loans run for thirty days, and a day is a second." % VrakiDate.first_year(), 15))
	var edit := LineEdit.new()
	edit.text = _name
	edit.max_length = 28
	edit.custom_minimum_size.y = Ui.TAP
	edit.text_changed.connect(func(t: String) -> void: _name = t)
	_box.add_child(Ui.text("What's it called?", 14, Ui.DIM))
	_box.add_child(edit)
	_box.add_child(Ui.text("Who stands behind it, for the first thirty years?", 14, Ui.DIM))
	for b: Dictionary in Backers.offers({}, VrakiDate.first_year(), 1):
		_box.add_child(BackerCard.make(b, VrakiDate.first_year(), "", false, func() -> void:
			_backer = b.id
			var at := _scroll.scroll_vertical
			_build()
			_scroll.set_deferred("scroll_vertical", at), b.id == _backer))
	var go := Ui.main_button("Open the book" if _backer != "" else "Pick who stands behind it", func() -> void:
		Sound.play("open")
		Game.start(_name.strip_edges() if _name.strip_edges() != "" else "The Lenders", _backer))
	go.disabled = _backer == ""
	_box.add_child(go)
	_box.add_child(Ui.button("Back", func() -> void:
		_picking = false
		_build()))
