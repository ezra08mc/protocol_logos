class_name FilesContent
extends Control

## File Manager realistis berbasis hierarki direktori dari res://data/files_data.json.

signal file_inspected(file_name: String, file_path: String)
signal open_vim_requested(file_entry: Dictionary)
signal file_renamed(old_name: String, new_name: String, file_entry: Dictionary)
signal rename_mode_changed(active: bool)

const FILES_PATH := "res://data/files_data.json"

@onready var up_button: Button = %UpButton
@onready var cwd_label: Label = %CwdLabel
@onready var list_panel: PanelContainer = %ListPanel
@onready var file_list_scroll: ScrollContainer = %FileListScroll
@onready var file_list: VBoxContainer = %FileList
@onready var preview_panel: PanelContainer = %PreviewPanel
@onready var path_label: Label = %PathLabel
@onready var open_vim_btn: Button = %OpenVimBtn
@onready var rename_btn: Button = %RenameBtn
@onready var rename_row: HBoxContainer = %RenameRow
@onready var rename_input: LineEdit = %RenameInput
@onready var rename_apply_btn: Button = %RenameApplyBtn
@onready var rename_cancel_btn: Button = %RenameCancelBtn
@onready var meta_label: Label = %MetaLabel
@onready var preview_scroll: ScrollContainer = %PreviewScroll
@onready var preview_body: RichTextLabel = %PreviewBody

var _all_files: Array[Dictionary] = []
var _all_dirs: Dictionary = {} # dir_path -> true
var _current_dir := "/"
var _items: Array[Dictionary] = []
var _buttons: Array[Button] = []
var _selected := 0
var _focus_pane := 0 # 0 = daftar, 1 = pratinjau
var _input_active := true


func _ready() -> void:
	_load_files()
	up_button.pressed.connect(_go_up_dir)
	open_vim_btn.pressed.connect(_open_selected_in_vim)
	rename_btn.pressed.connect(_begin_rename)
	rename_apply_btn.pressed.connect(_apply_rename)
	rename_cancel_btn.pressed.connect(_cancel_rename)
	rename_input.text_submitted.connect(func(_t: String) -> void: _apply_rename())
	_open_directory("/")
	_refresh_pane_visual()


func set_input_active(active: bool) -> void:
	_input_active = active


func add_runtime_file(entry: Dictionary) -> void:
	var fpath := str(entry.get("path", ""))
	var fid := str(entry.get("id", ""))
	for i in _all_files.size():
		var ex := _all_files[i]
		if str(ex.get("path", "")) == fpath or (not fid.is_empty() and str(ex.get("id", "")) == fid):
			_all_files[i] = entry.duplicate(true)
			_register_parent_dirs(fpath)
			if is_node_ready():
				_open_directory(_current_dir)
			return
	_all_files.append(entry.duplicate(true))
	_register_parent_dirs(fpath)
	if is_node_ready():
		_open_directory(_current_dir)


func reload_for_day() -> void:
	_all_files.clear()
	_all_dirs.clear()
	_load_files()
	if is_node_ready():
		_open_directory(_current_dir)


func focus_primary() -> void:
	_input_active = true


func _load_files() -> void:
	_all_dirs["/"] = true
	if not FileAccess.file_exists(FILES_PATH):
		return
	var file := FileAccess.open(FILES_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		var root := parsed as Dictionary
		if root.get("files") is Dictionary:
			var files_dict: Dictionary = root["files"]
			for id in files_dict:
				if files_dict[id] is Dictionary:
					var entry: Dictionary = files_dict[id]
					if int(entry.get("available_day", 1)) <= LogosState.current_day:
						_all_files.append(entry)
						_register_parent_dirs(str(entry.get("path", "")))


func _register_parent_dirs(full_path: String) -> void:
	var parts := full_path.split("/", false)
	var acc := ""
	for i in range(parts.size() - 1):
		acc += "/" + parts[i]
		_all_dirs[acc] = true


func _open_directory(dir_path: String) -> void:
	_current_dir = dir_path
	cwd_label.text = "Direktori: %s" % _current_dir
	up_button.disabled = (_current_dir == "/")
	_items.clear()

	if _current_dir != "/":
		_items.append({"kind": "up", "name": "..", "path": _parent_dir(_current_dir), "size": "<DIR>"})

	var direct_subdirs: Array[String] = []
	for d in _all_dirs.keys():
		var d_str := str(d)
		if d_str != _current_dir and _parent_dir(d_str) == _current_dir:
			direct_subdirs.append(d_str)
	direct_subdirs.sort()

	for sd in direct_subdirs:
		_items.append({
			"kind": "dir",
			"name": sd.get_file() + "/",
			"path": sd,
			"size": "<DIR>",
			"perms": "drwxr-xr-x",
			"modified": "18:00"
		})

	var direct_files: Array[Dictionary] = []
	for entry in _all_files:
		var fpath := str(entry.get("path", ""))
		if _parent_dir(fpath) == _current_dir:
			direct_files.append(entry)
	direct_files.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a.get("name", "")) < str(b.get("name", ""))
	)

	for f in direct_files:
		_items.append({
			"kind": "file",
			"id": str(f.get("id", "")),
			"name": str(f.get("name", str(f.get("path", "")).get_file())),
			"path": str(f.get("path", "")),
			"size": str(f.get("size", "128 B")),
			"perms": str(f.get("perms", "-rw-r--r--")),
			"modified": str(f.get("modified", "18:00")),
			"encrypted": bool(f.get("encrypted", false)),
			"cp_cost": int(f.get("cp_cost", 0)),
			"content": str(f.get("content", ""))
		})

	_rebuild_buttons()
	if not _items.is_empty():
		_select_index(0)


func _parent_dir(p: String) -> String:
	if p == "/" or p.is_empty():
		return "/"
	var trimmed := p.trim_suffix("/")
	var idx := trimmed.rfind("/")
	if idx <= 0:
		return "/"
	return trimmed.substr(0, idx)


func _rebuild_buttons() -> void:
	for c in file_list.get_children():
		c.queue_free()
	_buttons.clear()

	for i in _items.size():
		var _item := _items[i]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0.0, 32.0)
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_filter = Control.MOUSE_FILTER_PASS
		btn.toggle_mode = true
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.theme_type_variation = &"DockButton"
		btn.gui_input.connect(_on_item_gui_input.bind(i))
		file_list.add_child(btn)
		_buttons.append(btn)


func _on_item_gui_input(event: InputEvent, index: int) -> void:
	if not (event is InputEventMouseButton):
		return
	var mb := event as InputEventMouseButton
	if not mb.pressed:
		return
	var open_mode := str(AppSettings.load_all().get("mouse_open_mode", "single"))
	if mb.button_index == MOUSE_BUTTON_LEFT:
		_focus_pane = 0
		_select_index(index)
		_refresh_pane_visual()
		if open_mode == "single" or AppSettings.using_gamepad or (open_mode == "double" and mb.double_click):
			_activate_item(index)
	elif mb.button_index == MOUSE_BUTTON_RIGHT and open_mode == "right":
		_focus_pane = 0
		_select_index(index)
		_refresh_pane_visual()
		_activate_item(index)


func _select_index(index: int) -> void:
	if index < 0 or index >= _items.size():
		return
	_selected = index
	for i in _buttons.size():
		var it: Dictionary = _items[i]
		var is_sel: bool = i == index
		var cursor: String = ">" if is_sel else " "
		var item_locked: bool = str(it.get("kind", "")) == "file" and bool(it.get("encrypted", false)) and not LogosState.is_file_unlocked(str(it.get("id", "")))
		var tag: String = "[DIR]" if str(it.get("kind", "")) != "file" else ("[LCK]" if item_locked else "[FIL]")
		var item_name: String = str(it.get("name", ""))
		var item_size: String = str(it.get("size", ""))
		_buttons[i].text = "%s %s %-15s %6s" % [cursor, tag, item_name, item_size]
		_buttons[i].set_pressed_no_signal(is_sel)

	var sel: Dictionary = _items[index]
	if sel["kind"] == "file":
		var entry_id: String = str(sel.get("id", ""))
		var is_locked: bool = bool(sel.get("encrypted", false)) and not LogosState.is_file_unlocked(entry_id)
		path_label.text = str(sel.get("path", ""))
		meta_label.text = "%s  ·  %s  ·  diubah %s" % [
			str(sel.get("perms", "-rw-r--r--")),
			str(sel.get("size", "")),
			str(sel.get("modified", "18:00"))
		]
		if is_locked:
			open_vim_btn.visible = false
			rename_btn.visible = false
			rename_row.visible = false
			preview_body.text = "[BERKAS TERENKRIPSI // TERKUNCI]\nJalur : %s\nBiaya : %d CP\n\nBuka Terminal lalu jalankan:\n  decrypt %s" % [
				str(sel.get("path", "")),
				int(sel.get("cp_cost", 25)),
				str(sel.get("name", ""))
			]
			preview_scroll.scroll_vertical = 0
		else:
			open_vim_btn.visible = true
			rename_btn.visible = true
			var fid := str(sel.get("path", ""))
			var txt := str(NotepadContent._saved_edits.get(fid, sel.get("content", "")))
			preview_body.text = txt
			preview_scroll.scroll_vertical = 0
			file_inspected.emit(str(sel.get("name", "")), str(sel.get("path", "")))
	elif sel["kind"] == "dir":
		open_vim_btn.visible = false
		rename_btn.visible = false
		rename_row.visible = false
		path_label.text = str(sel.get("path", ""))
		meta_label.text = "%s  ·  Direktori  ·  Tekan Enter / → untuk masuk" % str(sel.get("perms", "drwxr-xr-x"))
		preview_body.text = "(Direktori %s)" % str(sel.get("path", ""))
	else:
		open_vim_btn.visible = false
		rename_btn.visible = false
		rename_row.visible = false
		path_label.text = str(sel.get("path", "/"))
		meta_label.text = "Kembali ke direktori induk"
		preview_body.text = "(Induk: %s)" % str(sel.get("path", "/"))

	if index >= 0 and index < _buttons.size():
		file_list_scroll.ensure_control_visible(_buttons[index])


func _begin_rename() -> void:
	if _selected < 0 or _selected >= _items.size():
		return
	var sel := _items[_selected]
	if str(sel.get("kind", "")) != "file":
		return
	SoundFx.play(&"click")
	rename_row.visible = true
	rename_input.text = str(sel.get("name", ""))
	rename_input.grab_focus()
	rename_input.select_all()
	rename_mode_changed.emit(true)


func _cancel_rename() -> void:
	rename_row.visible = false
	rename_mode_changed.emit(false)
	SoundFx.play(&"click")


func inject_virtual_char(ch: String) -> void:
	if not rename_row.visible:
		return
	rename_input.grab_focus()
	rename_input.insert_text_at_caret(ch)
	SoundFx.play(&"type")


func inject_virtual_backspace() -> void:
	if not rename_row.visible:
		return
	rename_input.grab_focus()
	if rename_input.text.length() > 0:
		rename_input.delete_char_at_caret()


func inject_virtual_enter() -> void:
	if rename_row.visible:
		_apply_rename()


func inject_virtual_escape() -> void:
	if rename_row.visible:
		_cancel_rename()


func _apply_rename() -> void:
	if _selected < 0 or _selected >= _items.size():
		rename_row.visible = false
		return
	var sel := _items[_selected]
	if str(sel.get("kind", "")) != "file":
		rename_row.visible = false
		return
	var clean_name := rename_input.text.strip_edges().replace("/", "").replace("\\", "")
	if clean_name.is_empty():
		SoundFx.play(&"error")
		return
	var old_name := str(sel.get("name", ""))
	var old_path := str(sel.get("path", ""))
	if clean_name == old_name:
		rename_row.visible = false
		return
	var parent_p := _parent_dir(old_path)
	var new_path := ("/" + clean_name) if parent_p == "/" else (parent_p + "/" + clean_name)
	var updated_entry: Dictionary = {}
	for i in _all_files.size():
		if str(_all_files[i].get("path", "")) == old_path:
			_all_files[i]["name"] = clean_name
			_all_files[i]["path"] = new_path
			if NotepadContent._saved_edits.has(old_path):
				NotepadContent._saved_edits[new_path] = NotepadContent._saved_edits[old_path]
			updated_entry = _all_files[i].duplicate(true)
			break
	rename_row.visible = false
	rename_mode_changed.emit(false)
	SoundFx.play(&"save")
	_open_directory(_current_dir)
	for idx in _items.size():
		if str(_items[idx].get("path", "")) == new_path:
			_select_index(idx)
			break
	if not updated_entry.is_empty():
		file_renamed.emit(old_name, clean_name, updated_entry)


func _open_selected_in_vim() -> void:
	if _selected < 0 or _selected >= _items.size():
		return
	var sel := _items[_selected]
	if sel.get("kind") == "file":
		if bool(sel.get("encrypted", false)) and not LogosState.is_file_unlocked(str(sel.get("id", ""))):
			SoundFx.play(&"error")
			return
		file_inspected.emit(str(sel.get("name", "")), str(sel.get("path", "")))
		open_vim_requested.emit(sel.duplicate(true))


func _activate_item(index: int) -> void:
	if index < 0 or index >= _items.size():
		return
	SoundFx.play(&"click")
	var sel := _items[index]
	if sel["kind"] == "dir" or sel["kind"] == "up":
		_open_directory(str(sel.get("path", "/")))
	else:
		if bool(sel.get("encrypted", false)) and not LogosState.is_file_unlocked(str(sel.get("id", ""))):
			SoundFx.play(&"error")
			return
		file_inspected.emit(str(sel.get("name", "")), str(sel.get("path", "")))
		open_vim_requested.emit(sel.duplicate(true))


func _go_up_dir() -> void:
	if _current_dir != "/":
		_open_directory(_parent_dir(_current_dir))


func handle_undo() -> bool:
	if rename_row.visible:
		_cancel_rename()
		return true
	if _focus_pane == 1:
		_focus_pane = 0
		_refresh_pane_visual()
		return true
	if _current_dir != "/":
		_go_up_dir()
		return true
	return false


func _refresh_pane_visual() -> void:
	list_panel.modulate = Color.WHITE if _focus_pane == 0 else Color("#d0d0d0")
	preview_panel.modulate = Color.WHITE if _focus_pane == 1 else Color("#d0d0d0")


func _input(event: InputEvent) -> void:
	if not _input_active or not is_visible_in_tree():
		return
	if rename_row.visible:
		if event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
			_cancel_rename()
			get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	if key.meta_pressed or key.alt_pressed or key.ctrl_pressed:
		return

	if key.keycode == KEY_TAB:
		_focus_pane = 1 - _focus_pane
		_refresh_pane_visual()
		get_viewport().set_input_as_handled()
		return

	if _items.is_empty():
		return

	var scheme := str(AppSettings.load_all().get("nav_scheme", "arrows"))
	var dir := AppSettings.nav_dir(key.keycode, scheme)

	if dir.y < 0:
		if _focus_pane == 0:
			SoundFx.play(&"nav")
			_select_index((_selected - 1 + _items.size()) % _items.size())
		else:
			preview_scroll.scroll_vertical = maxi(0, preview_scroll.scroll_vertical - 40)
	elif dir.y > 0:
		if _focus_pane == 0:
			SoundFx.play(&"nav")
			_select_index((_selected + 1) % _items.size())
		else:
			preview_scroll.scroll_vertical += 40
	elif dir.x > 0 or key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		_activate_item(_selected)
	elif dir.x < 0 or key.keycode == KEY_BACKSPACE:
		if _focus_pane == 1:
			_focus_pane = 0
			_refresh_pane_visual()
		else:
			_go_up_dir()
	elif key.keycode == KEY_F2 and rename_btn.visible:
		_begin_rename()
	else:
		return
	get_viewport().set_input_as_handled()
