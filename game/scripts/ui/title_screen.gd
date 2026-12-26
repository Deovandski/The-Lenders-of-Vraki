class_name TitleScreen
extends Control
## The first screen: go on, start a house, open a save.

var _backer := ""
# i18n: What a new house is called, until the player gives it a name
var _name := Words.say("The Lenders")
var _box := VBoxContainer.new()
var _scroll: ScrollContainer
## Under the list of backers and always in sight: back, and start.
var _foot := HBoxContainer.new()
var _picking := false
var _town := NightTown.new()
var _shade := TextureRect.new()
var _logo: TextureRect
var _line: Label
var _room: Control
var _wide := false


func _ready() -> void:
	theme = Ui.theme()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for p: Control in [_town, _shade]:
		p.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		add_child(p)
	_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shade.mouse_filter = MOUSE_FILTER_IGNORE
	_box.size_flags_horizontal = SIZE_EXPAND_FILL
	_box.size_flags_vertical = SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", 10)
	_scroll = Ui.scroll(_box)
	add_child(_scroll)
	_foot.add_theme_constant_override("separation", 8)
	_foot.minimum_size_changed.connect(func() -> void:
		if _picking:
			_fit())
	add_child(_foot)
	_wide = _is_wide()
	resized.connect(_fit)
	_box.sort_children.connect(_stand)
	_build()


## Beside the town on a computer, above and under it on a phone.
func _is_wide() -> bool:
	return size.x > size.y * 1.2


func _fit() -> void:
	var w := minf(460.0, size.x - 32.0)
	var x := (size.x - w) / 2.0
	if _is_wide() and not _picking:
		w = 400.0
		x = size.x * 0.05
	var foot := 0.0
	if _picking:
		foot = _foot.get_combined_minimum_size().y
		Ui.put(_foot, Vector2(x, size.y - 12.0 - foot), Vector2(w, foot))
		foot += 10.0
	Ui.put(_scroll, Vector2(x, 12.0), Vector2(w, size.y - 24.0 - foot))
	_stand()
	# The rest waits while somebody types the name: a phone's keyboard makes the screen shorter.
	if _picking:
		return
	_logo.custom_minimum_size.y = 168.0 if _is_wide() else (140.0 if size.y > 700.0 else 112.0)
	if _wide != _is_wide():
		_wide = _is_wide()
		_build.call_deferred()


## Puts the office where nothing covers it, and darkens the town behind the words.
func _stand() -> void:
	var shade := GradientTexture2D.new()
	shade.gradient = Gradient.new()
	if _picking:
		_town.stand(size * 0.5)
		shade.gradient.colors = PackedColorArray([Color(Ui.NIGHT, 0.88), Color(Ui.NIGHT, 0.88)])
	elif _wide:
		var free := _scroll.position.x + _scroll.size.x
		_town.stand(Vector2((free + size.x) / 2.0, size.y * 0.76))
		shade.gradient.colors = PackedColorArray([Color(Ui.NIGHT, 0.92), Color(Ui.NIGHT, 0.0)])
		shade.fill_from = Vector2(free / size.x * 0.75, 0.0)
		shade.fill_to = Vector2(free / size.x * 1.3, 0.0)
	else:
		var foot := _scroll.position.y + _room.position.y + _room.size.y
		# Its flag stays under the words, as long as the door stays in sight.
		var flag := _scroll.position.y + _line.position.y + _line.size.y + NightTown.TALL * _town.zoom()
		_town.stand(Vector2(size.x / 2.0, clampf(flag, foot - 8.0, foot + 20.0)))
		shade.gradient.colors = PackedColorArray([Color(Ui.NIGHT, 0.0), Color(Ui.NIGHT, 0.94)])
		shade.fill_from = Vector2(0.0, foot / size.y - 0.04)
		shade.fill_to = Vector2(0.0, foot / size.y + 0.1)
	_shade.texture = shade


func _build() -> void:
	Ui.empty(_box)
	Ui.empty(_foot)
	_foot.visible = _picking
	if _picking:
		_pick()
		# Only now: a list that's measured while it's empty can't be scrolled afterwards.
		_fit()
		return
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	# The game's name, in the series' own letters (tools/hero_art.py).
	_logo = TextureRect.new()
	_logo.texture = load("res://assets/menu/title.png")
	_logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_box.add_child(_logo)
	_line = Ui.text(Words.say("Seven centuries. Everybody owes you something."), 16, Ui.GOLD)
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.add_theme_color_override("font_outline_color", Ui.NIGHT)
	_line.add_theme_constant_override("outline_size", 6)
	_box.add_child(_line)
	_room = Control.new()
	_room.mouse_filter = MOUSE_FILTER_IGNORE
	_room.custom_minimum_size.y = 18.0 if _wide else 90.0
	if not _wide:
		_room.size_flags_vertical = SIZE_EXPAND_FILL
	_box.add_child(_room)
	var running := Saves.load_now()
	if not running.is_empty():
		_box.add_child(Ui.main_button(Words.say("Go on") + "\n" + Words.say("{house}, {date}", {"house": running.name, "date": VrakiDate.words(int(running.day))}), func() -> void: Game.open_save(running, true)))
		_box.add_child(Ui.button(Words.say("Start a new house"), _start))
	else:
		_box.add_child(Ui.main_button(Words.say("Start a house"), _start))
	_box.add_child(Ui.button(Words.say("Open a save"), func() -> void: Menus.saves(self)))
	_box.add_child(Ui.row([Ui.button(Words.say("Achievements"), func() -> void: Menus.medals(self)), Ui.button(Words.say("Settings"), func() -> void: Menus.settings(self))]))
	var credit := Ui.text(Words.say("From Deovandski's #HusbandOutWorld world. An early version: the numbers, the town pictures and the words are still being settled."), 12, Ui.DIM)
	credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(credit)
	_fit()


func _start() -> void:
	_picking = true
	_build()
	_scroll.scroll_vertical = 0


func _pick() -> void:
	_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	_box.add_child(Ui.title(Words.say("A new house"), 26))
	_box.add_child(Chip.rows([
		{"icon": "book", "name": Words.say("The year"), "value": str(VrakiDate.first_year()), "about": Words.say("The story runs from {from} to {to}.", {"from": VrakiDate.first_year(), "to": int(VrakiDate.config().end_year)})},
		{"kind": "loan-days", "value": VrakiDate.brief(int(Lending.eco().loan_days))},
		{"kind": "day-length", "value": VrakiDate.real_time(1)}]))
	# Open for somebody who has never played, one line for everybody else.
	_box.add_child(Fold.make("how-it-works", Words.say("How it works"), func() -> Array:
		return [Ui.text(Words.say("You run a guild that lends money. It's the year {year}. Loans run for thirty days, and a day is a second.", {"year": VrakiDate.first_year()}), 15)], [], "info", Saves.list().is_empty() and Saves.medals().is_empty()))
	var edit := LineEdit.new()
	edit.text = _name
	edit.max_length = 28
	edit.custom_minimum_size.y = Ui.TAP
	edit.text_changed.connect(func(t: String) -> void: _name = t)
	_box.add_child(Ui.text(Words.say("What's it called?"), 14, Ui.DIM))
	_box.add_child(edit)
	_box.add_child(Ui.text(Words.say("Who stands behind it, for the first thirty years?"), 14, Ui.DIM))
	for b: Dictionary in Backers.offers({}, VrakiDate.first_year(), 1):
		_box.add_child(BackerCard.make(b, VrakiDate.first_year(), "", false, func() -> void:
			_backer = b.id
			var at := _scroll.scroll_vertical
			_build()
			_scroll.set_deferred("scroll_vertical", at), b.id == _backer))
	var go := Ui.main_button(Words.say("Open the book") if _backer != "" else Words.say("Pick who stands behind it"), func() -> void:
		Sound.play("open")
		Game.start(_name.strip_edges() if _name.strip_edges() != "" else Words.say("The Lenders"), _backer))
	go.disabled = _backer == ""
	go.size_flags_stretch_ratio = 2.5
	_foot.add_child(Ui.button(Words.say("Back"), func() -> void:
		_picking = false
		_build()))
	_foot.add_child(go)
