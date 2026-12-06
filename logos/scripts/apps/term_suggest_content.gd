class_name TermSuggestContent
extends Control

## Jendela terpisah di sebelah kanan Terminal untuk navigasi saran perintah & berkas (Tab / ↑↓←→).

signal chip_activated(index: int)
signal tab_requested
signal run_requested
signal grid_move_requested(dx: int, dy: int)
signal close_requested

@onready var suggest_hint: Label = %SuggestHint
@onready var tab_chip_btn: Button = %TabChipBtn
@onready var run_chip_btn: Button = %RunChipBtn
@onready var suggest_scroll: ScrollContainer = %SuggestScroll
@onready var suggestion_bar: GridContainer = %SuggestionBar

var _chip_buttons: Array[Button] = []
var _selected_idx := -1
var _input_active := false


func _ready() -> void:
	tab_chip_btn.pressed.connect(func() -> void: tab_requested.emit())
	run_chip_btn.pressed.connect(func() -> void: run_requested.emit())


func set_input_active(active: bool) -> void:
	_input_active = active


func bind_suggestions(items: Array[String], selected_idx: int, is_file: bool) -> void:
	_selected_idx = selected_idx
	if not is_node_ready():
		return
	suggest_hint.text = "↑↓←→ / Tab pilih %s · Enter jalan" % ("berkas" if is_file else "perintah")

	for c in suggestion_bar.get_children():
		c.queue_free()
	_chip_buttons.clear()

	for i in items.size():
		var item: String = items[i]
		var chip := Button.new()
		chip.custom_minimum_size = Vector2(0.0, 34.0)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.focus_mode = Control.FOCUS_NONE
		chip.toggle_mode = true
		chip.alignment = HORIZONTAL_ALIGNMENT_LEFT
		chip.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		chip.theme_type_variation = &"DockButton"
		chip.text = " " + item
		chip.pressed.connect(func() -> void: chip_activated.emit(i))
		suggestion_bar.add_child(chip)
		_chip_buttons.append(chip)

	_refresh_highlight()


func _refresh_highlight() -> void:
	for i in _chip_buttons.size():
		var sel: bool = (i == _selected_idx)
		_chip_buttons[i].set_pressed_no_signal(sel)
		_chip_buttons[i].modulate = Color("#8ef0c0") if sel else Color.WHITE
	if _selected_idx >= 0 and _selected_idx < _chip_buttons.size() and suggest_scroll != null:
		suggest_scroll.ensure_control_visible(_chip_buttons[_selected_idx])


func _input(event: InputEvent) -> void:
	if not _input_active or not is_visible_in_tree():
		return
	if not (event is InputEventKey):
		return
	var k := event as InputEventKey
	if not k.pressed or k.echo:
		return
	match k.keycode:
		KEY_TAB:
			tab_requested.emit()
		KEY_LEFT:
			grid_move_requested.emit(-1, 0)
		KEY_RIGHT:
			grid_move_requested.emit(1, 0)
		KEY_UP:
			grid_move_requested.emit(0, -1)
		KEY_DOWN:
			grid_move_requested.emit(0, 1)
		KEY_ENTER, KEY_KP_ENTER:
			run_requested.emit()
		KEY_ESCAPE:
			close_requested.emit()
		_:
			return
	get_viewport().set_input_as_handled()
