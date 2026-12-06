class_name NotepadContent
extends Control

## Notepad bergaya Vam ramah pemula untuk membaca & mencatat dokumen docs/*.md.

signal back_requested
signal file_saved(path: String, content: String)

const DOCS_PATH := "res://data/docs_data.json"

static var _saved_edits: Dictionary = {}

@onready var doc_tabs: HBoxContainer = %DocTabs
@onready var mode_button: Button = %ModeButton
@onready var save_button: Button = %SaveButton
@onready var quit_button: Button = %QuitButton
@onready var editor: CodeEdit = %Editor
@onready var status_label: Label = %StatusLabel
@onready var cmd_input: LineEdit = %CmdInput

var _docs: Array[Dictionary] = []
var _tab_buttons: Array[Button] = []
var _current_idx := 0
var _insert_mode := false
var _command_mode := false
var _input_active := true


func _ready() -> void:
	_load_docs()
	_rebuild_tabs()
	mode_button.pressed.connect(_toggle_insert_mode)
	save_button.pressed.connect(_save_current)
	quit_button.pressed.connect(func() -> void: back_requested.emit())
	cmd_input.text_submitted.connect(_on_command_submitted)
	editor.text_changed.connect(func() -> void: SoundFx.play(&"type"))
	cmd_input.text_changed.connect(func(_t: String) -> void: SoundFx.play(&"type"))
	editor.gui_input.connect(_on_editor_gui_input)
	if not _docs.is_empty():
		_open_doc(0)
	_set_insert_mode(false)


func open_docs_mode() -> void:
	if not _docs.is_empty():
		_open_doc(0)
	_set_insert_mode(false)


func open_external_file(entry: Dictionary) -> void:
	var target_path := str(entry.get("path", ""))
	var target_name := str(entry.get("name", target_path.get_file()))
	for i in _docs.size():
		var d := _docs[i]
		if (not target_path.is_empty() and str(d.get("path", "")) == target_path) or str(d.get("path", "")).get_file() == target_name:
			_open_doc(i)
			_set_insert_mode(false)
			return
	var doc_id := str(entry.get("id", target_path if not target_path.is_empty() else target_name))
	_docs.append({
		"id": doc_id,
		"path": target_path if not target_path.is_empty() else target_name,
		"title": target_name,
		"content": str(entry.get("content", "")),
	})
	_rebuild_tabs()
	_open_doc(_docs.size() - 1)
	_set_insert_mode(false)


func set_input_active(active: bool) -> void:
	_input_active = active


func focus_primary() -> void:
	_input_active = true
	editor.grab_focus()


func _load_docs() -> void:
	if not FileAccess.file_exists(DOCS_PATH):
		return
	var f := FileAccess.open(DOCS_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		var arr: Variant = (parsed as Dictionary).get("docs", [])
		if arr is Array:
			for item in arr:
				if item is Dictionary:
					_docs.append(item)


func _rebuild_tabs() -> void:
	for c in doc_tabs.get_children():
		c.queue_free()
	_tab_buttons.clear()
	for i in _docs.size():
		var d := _docs[i]
		var full_path := str(d.get("path", "docs/doc.md"))
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0.0, 30.0)
		btn.focus_mode = Control.FOCUS_NONE
		btn.toggle_mode = true
		btn.theme_type_variation = &"DockButton"
		btn.text = full_path.get_file() if _docs.size() > 2 else full_path
		btn.tooltip_text = full_path
		btn.pressed.connect(_open_doc.bind(i))
		doc_tabs.add_child(btn)
		_tab_buttons.append(btn)


func _open_doc(index: int) -> void:
	if index < 0 or index >= _docs.size():
		return
	_current_idx = index
	for i in _tab_buttons.size():
		_tab_buttons[i].set_pressed_no_signal(i == index)
	var doc_id := str(_docs[index].get("id", ""))
	var doc_path := str(_docs[index].get("path", ""))
	if _saved_edits.has(doc_path):
		editor.text = str(_saved_edits[doc_path])
	elif _saved_edits.has(doc_id):
		editor.text = str(_saved_edits[doc_id])
	else:
		editor.text = str(_docs[index].get("content", ""))
	editor.set_caret_line(0)
	editor.set_caret_column(0)
	_update_status("")


func _toggle_insert_mode() -> void:
	_set_insert_mode(not _insert_mode)


func _set_insert_mode(enabled: bool) -> void:
	_insert_mode = enabled
	_command_mode = false
	cmd_input.visible = false
	editor.editable = enabled
	mode_button.text = "Normal [Esc]" if enabled else "Mode Ketik [i]"
	if enabled:
		editor.grab_focus()
	_update_status("")


func handle_undo() -> bool:
	if _command_mode:
		_command_mode = false
		cmd_input.visible = false
		editor.grab_focus()
		return true
	if _insert_mode:
		_set_insert_mode(false)
		return true
	return false


func _save_current() -> void:
	if _current_idx < 0 or _current_idx >= _docs.size():
		return
	SoundFx.play(&"save")
	var doc_id := str(_docs[_current_idx].get("id", ""))
	var doc_path := str(_docs[_current_idx].get("path", ""))
	_saved_edits[doc_id] = editor.text
	if not doc_path.is_empty():
		_saved_edits[doc_path] = editor.text
	_docs[_current_idx]["content"] = editor.text
	_update_status("tersimpan (%d baris)" % editor.get_line_count())
	file_saved.emit(doc_path, editor.text)


func inject_char(ch: String) -> void:
	if _command_mode:
		cmd_input.insert_text_at_caret(ch)
		return
	if not _insert_mode:
		if ch == ":":
			_enter_command_mode()
			return
		_set_insert_mode(true)
		if ch == "i":
			return
	editor.insert_text_at_caret(ch)
	SoundFx.play(&"type")


func inject_backspace() -> void:
	if _command_mode:
		if cmd_input.text.length() > 0:
			cmd_input.delete_char_at_caret()
		return
	if not _insert_mode:
		_set_insert_mode(true)
	editor.backspace()


func inject_enter() -> void:
	if _command_mode:
		_on_command_submitted(cmd_input.text)
		return
	if not _insert_mode:
		_set_insert_mode(true)
	editor.insert_text_at_caret("\n")


func inject_escape() -> void:
	if not handle_undo():
		back_requested.emit()


func trigger_save() -> void:
	_save_current()


func _update_status(extra: String) -> void:
	var doc_path := str(_docs[_current_idx].get("path", "")) if not _docs.is_empty() else ""
	var mode_str := "-- INSERT --" if _insert_mode else "-- NORMAL --"
	if extra.is_empty():
		status_label.text = "%s  %s" % [mode_str, doc_path]
	else:
		status_label.text = "%s  %s  ·  %s" % [mode_str, doc_path, extra]


func _enter_command_mode() -> void:
	_command_mode = true
	_insert_mode = false
	editor.editable = false
	cmd_input.visible = true
	cmd_input.text = ":"
	cmd_input.grab_focus()
	cmd_input.caret_column = 1


func _on_command_submitted(raw: String) -> void:
	var cmd := raw.strip_edges().to_lower()
	_command_mode = false
	cmd_input.visible = false
	editor.grab_focus()
	match cmd:
		":w", "w":
			_save_current()
		":q", "q":
			back_requested.emit()
		":wq", "wq":
			_save_current()
			back_requested.emit()
		_:
			_update_status("perintah tidak dikenal: %s" % cmd)


func _on_editor_gui_input(event: InputEvent) -> void:
	if not _input_active:
		return
	if not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed:
		return
	if key.meta_pressed or key.alt_pressed or key.ctrl_pressed:
		return

	if _insert_mode:
		if key.keycode == KEY_ESCAPE:
			_set_insert_mode(false)
			get_viewport().set_input_as_handled()
		return

	# Mode NORMAL (Vam ramah pemula)
	match key.keycode:
		KEY_I:
			_set_insert_mode(true)
		KEY_J, KEY_DOWN:
			editor.set_caret_line(mini(editor.get_line_count() - 1, editor.get_caret_line() + 1))
		KEY_K, KEY_UP:
			editor.set_caret_line(maxi(0, editor.get_caret_line() - 1))
		KEY_SEMICOLON:
			if key.shift_pressed:
				_enter_command_mode()
		KEY_COLON:
			_enter_command_mode()
		KEY_TAB:
			if not _docs.is_empty():
				_open_doc((_current_idx + 1) % _docs.size())
		_:
			return
	get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if not _input_active or not is_visible_in_tree():
		return
	if not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	if key.meta_pressed or key.alt_pressed or key.ctrl_pressed:
		return

	if _command_mode:
		if key.keycode == KEY_ESCAPE:
			_command_mode = false
			cmd_input.visible = false
			editor.grab_focus()
			get_viewport().set_input_as_handled()
		return

	if not _insert_mode and key.keycode == KEY_TAB and not _docs.is_empty():
		_open_doc((_current_idx + 1) % _docs.size())
		get_viewport().set_input_as_handled()
		return

	if not _insert_mode and not editor.has_focus():
		var scheme := str(AppSettings.load_all().get("nav_scheme", "arrows"))
		var dir := AppSettings.nav_dir(key.keycode, scheme)
		if dir.y < 0:
			editor.set_caret_line(maxi(0, editor.get_caret_line() - 1))
			get_viewport().set_input_as_handled()
		elif dir.y > 0:
			editor.set_caret_line(mini(editor.get_line_count() - 1, editor.get_caret_line() + 1))
			get_viewport().set_input_as_handled()
		elif key.keycode == KEY_I:
			_set_insert_mode(true)
			get_viewport().set_input_as_handled()
