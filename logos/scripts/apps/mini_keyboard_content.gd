class_name MiniKeyboardContent
extends Control

## Keyboard mini on-screen khusus Gamepad di bawah Terminal / editor VAM.

signal key_char(ch: String)
signal backspace_pressed
signal enter_pressed
signal escape_pressed
signal save_pressed
signal close_requested

const ROWS := [
	["1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "_", "BKSP"],
	["q", "w", "e", "r", "t", "y", "u", "i", "o", "p", "/", "."],
	["a", "s", "d", "f", "g", "h", "j", "k", "l", ":", "\"", "ENT"],
	["CAPS", "z", "x", "c", "v", "b", "n", "m", ",", "?", "SPACE", "ESC", "SAVE"],
]

@onready var title_label: Label = %TitleLabel
@onready var mode_hint: Label = %ModeHint
@onready var rows_box: VBoxContainer = %RowsBox

var _grid_buttons: Array[Array] = []
var _caps := false
var _cursor_r := 1
var _cursor_c := 0
var _input_active := false


func _ready() -> void:
	_build_keys()
	_refresh_highlight()


func set_input_active(active: bool) -> void:
	_input_active = active
	_refresh_highlight()


func set_target_label(target_desc: String) -> void:
	if title_label != null:
		title_label.text = "KEYBOARD MINI (GAMEPAD) · %s" % target_desc


func _build_keys() -> void:
	for c in rows_box.get_children():
		c.queue_free()
	_grid_buttons.clear()

	for r in ROWS.size():
		var hbox := HBoxContainer.new()
		hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
		hbox.add_theme_constant_override("separation", 4)
		var row_btns: Array[Button] = []
		var row_tokens: Array = ROWS[r]
		for col_idx in row_tokens.size():
			var tok: String = str(row_tokens[col_idx])
			var btn := Button.new()
			btn.focus_mode = Control.FOCUS_NONE
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
			btn.custom_minimum_size = Vector2(28.0, 30.0)
			btn.theme_type_variation = &"DockButton"
			if tok == "SPACE":
				btn.size_flags_stretch_ratio = 2.4
			elif tok in ["BKSP", "ENT", "CAPS", "SAVE"]:
				btn.size_flags_stretch_ratio = 1.45
			btn.text = _label_for_token(tok)
			btn.pressed.connect(_on_key_pressed.bind(r, col_idx, tok))
			hbox.add_child(btn)
			row_btns.append(btn)
		rows_box.add_child(hbox)
		_grid_buttons.append(row_btns)


func _label_for_token(tok: String) -> String:
	match tok:
		"BKSP":
			return "⌫"
		"ENT":
			return "↵"
		"SPACE":
			return "Spasi"
		"CAPS":
			return "CAPS" if _caps else "caps"
		"ESC":
			return "Esc"
		"SAVE":
			return "Simpan"
		_:
			if _caps and tok.length() == 1 and tok >= "a" and tok <= "z":
				return tok.to_upper()
			return tok


func _refresh_labels() -> void:
	for r in ROWS.size():
		if r >= _grid_buttons.size():
			continue
		var row_btns: Array = _grid_buttons[r]
		var row_tokens: Array = ROWS[r]
		for c in mini(row_btns.size(), row_tokens.size()):
			var b := row_btns[c] as Button
			if b != null:
				b.text = _label_for_token(str(row_tokens[c]))


func _refresh_highlight() -> void:
	for r in _grid_buttons.size():
		var row_btns: Array = _grid_buttons[r]
		for c in row_btns.size():
			var b := row_btns[c] as Button
			if b == null:
				continue
			var sel: bool = _input_active and r == _cursor_r and c == _cursor_c
			b.modulate = Color("#8ef0c0") if sel else Color.WHITE


func _on_key_pressed(r: int, c: int, tok: String) -> void:
	_cursor_r = r
	_cursor_c = c
	_refresh_highlight()
	SoundFx.play(&"type")
	match tok:
		"BKSP":
			backspace_pressed.emit()
		"ENT":
			enter_pressed.emit()
		"SPACE":
			key_char.emit(" ")
		"CAPS":
			_caps = not _caps
			_refresh_labels()
		"ESC":
			escape_pressed.emit()
		"SAVE":
			save_pressed.emit()
		_:
			var out := tok
			if _caps and tok.length() == 1 and tok >= "a" and tok <= "z":
				out = tok.to_upper()
			key_char.emit(out)


func _input(event: InputEvent) -> void:
	if not _input_active or not is_visible_in_tree():
		return
	if not (event is InputEventKey):
		return
	var k := event as InputEventKey
	if not k.pressed or k.echo:
		return
	match k.keycode:
		KEY_UP:
			_cursor_r = posmod(_cursor_r - 1, _grid_buttons.size())
			_cursor_c = clampi(_cursor_c, 0, _grid_buttons[_cursor_r].size() - 1)
			_refresh_highlight()
		KEY_DOWN:
			_cursor_r = posmod(_cursor_r + 1, _grid_buttons.size())
			_cursor_c = clampi(_cursor_c, 0, _grid_buttons[_cursor_r].size() - 1)
			_refresh_highlight()
		KEY_LEFT:
			_cursor_c = posmod(_cursor_c - 1, _grid_buttons[_cursor_r].size())
			_refresh_highlight()
		KEY_RIGHT:
			_cursor_c = posmod(_cursor_c + 1, _grid_buttons[_cursor_r].size())
			_refresh_highlight()
		KEY_ENTER, KEY_KP_ENTER:
			if _cursor_r < ROWS.size() and _cursor_c < ROWS[_cursor_r].size():
				_on_key_pressed(_cursor_r, _cursor_c, str(ROWS[_cursor_r][_cursor_c]))
		KEY_ESCAPE:
			close_requested.emit()
		_:
			return
	get_viewport().set_input_as_handled()
