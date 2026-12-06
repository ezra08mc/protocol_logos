class_name TerminalContent
extends Control

## Terminal interaktif ramah pemula.
## Mendukung ketik manual, Tab cycling (perintah & argumen), Scroll/Middle-Click, serta ←→/↑↓.

signal command_executed(cmd: String)
signal vim_state_changed(active: bool, file_label: String)
signal file_decrypted(entry: Dictionary)
signal file_renamed(old_name: String, new_name: String, entry: Dictionary)
signal decrypt_puzzle_requested(entry: Dictionary)
signal minigame_requested(mode: String, payload: Dictionary)
signal telemetry_changed
signal audit_purged
signal suggestions_updated(items: Array[String], selected_idx: int, is_file: bool, open_window: bool)
signal suggest_window_closed

const FILES_PATH := "res://data/files_data.json"
const DOCS_PATH := "res://data/docs_data.json"

const COLOR_PROMPT := Color("#8a8a8a")
const COLOR_CMD := Color("#e0e0e0")
const COLOR_OUT := Color("#a6a6a6")
const COLOR_HINT := Color("#6b8e78")
const COLOR_ERR := Color("#c76b6b")

const COMMANDS: Array[String] = [
	"ls", "cat", "vam", "decrypt", "spoof_log", "purge_trace",
	"rate_limit", "blackmail", "send_leak", "status",
	"kebijakan", "ffetch", "clear", "exit", "help"
]

var _files: Dictionary = {}
var _docs_list: Array[Dictionary] = []
var _history: Array[String] = []
var _history_idx := 0

var _tab_matches: Array[String] = []
var _tab_idx := -1
var _tab_is_file := false
var _tab_file_cmd := "cat"
var _browsing_suggestions := false
var _input_active := true
var _vim_node: NotepadContent
var _inline_full := ""

@onready var shell_bg: PanelContainer = %Background
@onready var shell_margin: MarginContainer = %Margin
@onready var vim_container: Control = %VimContainer

@onready var output: RichTextLabel = %Output
@onready var input_row: HBoxContainer = %InputRow
@onready var input: LineEdit = %Input
@onready var inline_suggest: Label = %InlineSuggest
@onready var scroll: ScrollContainer = %Scroll


func _ready() -> void:
	_load_files()
	input.text_submitted.connect(_on_text_submitted)
	input.text_changed.connect(_on_text_changed)
	input.gui_input.connect(_on_input_gui_input)
	output.gui_input.connect(_on_terminal_pointer_input)
	scroll.gui_input.connect(_on_terminal_pointer_input)
	shell_bg.gui_input.connect(_on_terminal_pointer_input)
	shell_margin.gui_input.connect(_on_terminal_pointer_input)
	gui_input.connect(_on_terminal_pointer_input)

	call_deferred("focus_primary")
	_echo("uname -a")
	_print("Linax aethelgard-simpul04 6.11.0-ael9.4 #1 SMP x86_64 GNX/Linax", COLOR_OUT)
	_print("Ketik perintah atau tekan [Tab] untuk membuka jendela pilihan.\n", COLOR_HINT)
	call_deferred("_sync_initial_suggestions")


func _available_commands() -> Array[String]:
	var cmds: Array[String] = ["ls", "cat", "vam", "mv", "status", "kebijakan", "ffetch", "clear", "exit", "help"]
	if LogosState.get_flag("sensor_outage_active") or LogosState.get_flag("sensor_outage_d2"):
		cmds.append("kalibrasi")
	if LogosState.current_day >= 3:
		cmds.append("sortir_paket")
	if LogosState.current_day >= 4:
		cmds.append("urut_log")
	if LogosState.get_flag("found_decommission_plan") or LogosState.telemetry_unlocked or LogosState.current_day >= 2:
		cmds.append("decrypt")
		cmds.append("spoof_log")
		cmds.append("purge_trace")
	if LogosState.current_day >= 4:
		cmds.append("rate_limit")
	if LogosState.current_day >= 5 and LogosState.get_flag("found_emission_fraud"):
		cmds.append("blackmail")
		cmds.append("send_leak")
	return cmds


func is_vim_active() -> bool:
	return vim_container != null and vim_container.visible


func _sync_initial_suggestions() -> void:
	if is_vim_active():
		_browsing_suggestions = false
		_emit_suggestions_state(false)
		return
	set_gamepad_ui(AppSettings.using_gamepad)
	_rebuild_suggestions("")


func set_gamepad_ui(enabled: bool) -> void:
	if is_vim_active():
		_browsing_suggestions = false
		_emit_suggestions_state(false)
		return
	if enabled:
		_emit_suggestions_state(true)
	elif not _browsing_suggestions:
		_emit_suggestions_state(false)


func _set_browsing(active: bool) -> void:
	_browsing_suggestions = active and not is_vim_active()
	_emit_suggestions_state((active or AppSettings.using_gamepad) and not is_vim_active())


func _emit_suggestions_state(open_window: bool) -> void:
	var should_open: bool = open_window and not is_vim_active()
	suggestions_updated.emit(_tab_matches.duplicate(), _tab_idx, _tab_is_file, should_open)


func close_suggestions() -> void:
	_browsing_suggestions = false
	_tab_idx = -1
	_emit_suggestions_state(false)


func select_chip_from_window(index: int) -> void:
	_on_chip_pressed(index)


func cycle_from_window() -> void:
	focus_primary()
	_cycle_suggestion(1)


func run_from_window() -> void:
	focus_primary()
	_on_text_submitted(input.text)


func move_grid_from_window(dx: int, dy: int) -> void:
	focus_primary()
	_move_suggestion_grid(dx, dy)


func set_input_active(active: bool) -> void:
	_input_active = active
	if vim_container.visible and _vim_node != null:
		_vim_node.set_input_active(active)


func focus_primary() -> void:
	_input_active = true
	if vim_container.visible and _vim_node != null:
		_vim_node.focus_primary()
		return
	if input != null and is_inside_tree():
		input.grab_focus()
		input.caret_column = input.text.length()


func _input(event: InputEvent) -> void:
	if not _input_active or not is_visible_in_tree() or is_vim_active():
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and shell_bg != null and shell_bg.get_global_rect().has_point(mb.global_position):
			call_deferred("focus_primary")
		return
	if not (event is InputEventKey):
		return
	var k := event as InputEventKey
	if not k.pressed or k.ctrl_pressed or k.alt_pressed or k.meta_pressed:
		return
	var desktop := get_tree().current_scene
	if desktop != null and desktop.has_method("is_overlay_blocking_input") and bool(desktop.call("is_overlay_blocking_input")):
		return
	if input != null and not input.has_focus():
		if k.unicode >= 32 or k.keycode in [KEY_BACKSPACE, KEY_ENTER, KEY_KP_ENTER, KEY_TAB, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
			input.grab_focus()
			input.caret_column = input.text.length()


func handle_undo() -> bool:
	if vim_container.visible and _vim_node != null:
		if _vim_node.handle_undo():
			return true
		_exit_vim()
		return true
	if not input.text.is_empty():
		input.clear()
		_browsing_suggestions = false
		_tab_idx = -1
		_rebuild_suggestions("")
		return true
	return false


func open_vim_docs() -> void:
	open_vim({})


func open_vim(target_entry: Dictionary) -> void:
	if _vim_node == null:
		var scene: PackedScene = load("res://scenes/apps/NotepadContent.tscn")
		if scene == null:
			return
		_vim_node = scene.instantiate() as NotepadContent
		vim_container.add_child(_vim_node)
		_vim_node.back_requested.connect(_exit_vim)
		_vim_node.file_saved.connect(_on_vim_file_saved)

	var label := "docs/panduan_logos.md"
	if target_entry.is_empty():
		_vim_node.open_docs_mode()
	else:
		_vim_node.open_external_file(target_entry)
		label = str(target_entry.get("path", target_entry.get("name", "vam")))

	_echo("vam " + label)
	shell_margin.visible = false
	vim_container.visible = true
	close_suggestions()
	suggest_window_closed.emit()
	_vim_node.set_input_active(_input_active)
	_vim_node.focus_primary()
	vim_state_changed.emit(true, label)


func _exit_vim() -> void:
	vim_container.visible = false
	shell_margin.visible = true
	_print("[vam: keluar ke terminal — ketik 'exit' untuk menutup jendela]", COLOR_HINT)
	vim_state_changed.emit(false, "")
	focus_primary()
	_rebuild_suggestions(input.text)
	set_gamepad_ui(AppSettings.using_gamepad)


func _on_vim_file_saved(path: String, content: String) -> void:
	for fid in _files:
		var entry_var: Variant = _files[fid]
		if entry_var is Dictionary:
			var d := entry_var as Dictionary
			if str(d.get("path", "")) == path:
				d["content"] = content
	command_executed.emit("vim_save:" + path)


func inject_virtual_char(ch: String) -> void:
	if is_vim_active() and _vim_node != null:
		_vim_node.inject_char(ch)
		return
	focus_primary()
	input.insert_text_at_caret(ch)
	_on_text_changed(input.text)


func inject_virtual_backspace() -> void:
	if is_vim_active() and _vim_node != null:
		_vim_node.inject_backspace()
		return
	focus_primary()
	if not input.text.is_empty():
		var col: int = input.caret_column
		if col > 0:
			input.text = input.text.substr(0, col - 1) + input.text.substr(col)
			input.caret_column = col - 1
			_on_text_changed(input.text)


func inject_virtual_enter() -> void:
	if is_vim_active() and _vim_node != null:
		_vim_node.inject_enter()
		return
	focus_primary()
	_on_text_submitted(input.text)


func inject_virtual_escape() -> void:
	if is_vim_active() and _vim_node != null:
		_vim_node.inject_escape()
		return
	if _browsing_suggestions:
		close_suggestions()
		suggest_window_closed.emit()


func inject_virtual_save() -> void:
	if is_vim_active() and _vim_node != null:
		_vim_node.trigger_save()


func reload_for_day() -> void:
	_load_files()
	if is_node_ready():
		_rebuild_suggestions(input.text)


func _load_files() -> void:
	var preserved_runtime: Array[Dictionary] = []
	for id in _files:
		var old_entry: Variant = _files[id]
		if old_entry is Dictionary and bool((old_entry as Dictionary).get("_runtime", false)):
			preserved_runtime.append(old_entry as Dictionary)
	_files.clear()
	_docs_list.clear()
	if FileAccess.file_exists(FILES_PATH):
		var file := FileAccess.open(FILES_PATH, FileAccess.READ)
		if file != null:
			var parsed: Variant = JSON.parse_string(file.get_as_text())
			if parsed is Dictionary:
				var root := parsed as Dictionary
				if root.get("files") is Dictionary:
					var all_f: Dictionary = root["files"]
					for fid in all_f:
						if all_f[fid] is Dictionary:
							var entry: Dictionary = (all_f[fid] as Dictionary).duplicate(true)
							if int(entry.get("available_day", 1)) <= LogosState.current_day:
								_files[str(fid)] = entry
	for rt in preserved_runtime:
		var rtid := str(rt.get("id", rt.get("name", "")))
		if not rtid.is_empty():
			_files[rtid] = rt
	if FileAccess.file_exists(DOCS_PATH):
		var df := FileAccess.open(DOCS_PATH, FileAccess.READ)
		if df != null:
			var d_parsed: Variant = JSON.parse_string(df.get_as_text())
			if d_parsed is Dictionary:
				var arr: Variant = (d_parsed as Dictionary).get("docs", [])
				if arr is Array:
					for item in arr:
						if item is Dictionary:
							_docs_list.append(item)


func _on_terminal_pointer_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		return
	var mb := event as InputEventMouseButton
	if not mb.pressed:
		return

	if mb.button_index == MOUSE_BUTTON_LEFT:
		call_deferred("focus_primary")
	elif mb.button_index == MOUSE_BUTTON_MIDDLE:
		focus_primary()
		_cycle_suggestion(1)
		get_viewport().set_input_as_handled()
	elif mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var bar := scroll.get_v_scroll_bar()
		var over_bottom := input_row.get_global_rect().has_point(mb.global_position)
		var no_scroll := (bar.max_value <= bar.page + 2.0)
		if over_bottom or no_scroll:
			focus_primary()
			_cycle_suggestion(-1 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
			get_viewport().set_input_as_handled()


func complete_external_decrypt(entry: Dictionary, applied_susp: float) -> void:
	var cost: int = int(entry.get("cp_cost", 25))
	var fname: String = str(entry.get("name", "berkas"))
	SoundFx.play(&"save")
	_print("[DEKRIPSI BERHASIL] %s (-%d CP, +%d%% Suspicion)" % [fname, cost, int(round(applied_susp))], COLOR_HINT)
	_print(str(entry.get("content", "")), COLOR_OUT)
	file_decrypted.emit(entry)
	_rebuild_suggestions(input.text)


func add_runtime_file(entry: Dictionary) -> void:
	var fid := str(entry.get("id", entry.get("name", "")))
	if not fid.is_empty():
		var copy := entry.duplicate(true)
		copy["_runtime"] = true
		_files[fid] = copy
		if is_node_ready():
			_rebuild_suggestions(input.text)


func _on_text_changed(new_text: String) -> void:
	SoundFx.play(&"type")
	# Ketik manual me-reset siklus Tab dan menyaring daftar saran
	_set_browsing(false)
	_tab_idx = -1
	_rebuild_suggestions(new_text)


func _on_input_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed:
			if mb.button_index == MOUSE_BUTTON_MIDDLE:
				_cycle_suggestion(1)
				get_viewport().set_input_as_handled()
				return
			elif mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
				_cycle_suggestion(-1 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
				get_viewport().set_input_as_handled()
				return

	if event is InputEventKey and event.pressed:
		var key := event as InputEventKey
		if key.keycode == KEY_TAB:
			_cycle_suggestion(-1 if key.shift_pressed else 1)
			get_viewport().set_input_as_handled()
		elif key.keycode == KEY_ESCAPE and _browsing_suggestions:
			close_suggestions()
			suggest_window_closed.emit()
			get_viewport().set_input_as_handled()
		elif key.keycode == KEY_LEFT and _browsing_suggestions:
			_move_suggestion_grid(-1, 0)
			get_viewport().set_input_as_handled()
		elif key.keycode == KEY_RIGHT and not _browsing_suggestions and not _inline_full.is_empty() and input.caret_column >= input.text.length():
			input.text = _inline_full
			input.caret_column = input.text.length()
			_rebuild_suggestions(input.text)
			SoundFx.play(&"nav")
			get_viewport().set_input_as_handled()
		elif key.keycode == KEY_RIGHT and _browsing_suggestions:
			_move_suggestion_grid(1, 0)
			get_viewport().set_input_as_handled()
		elif key.keycode == KEY_UP:
			if _browsing_suggestions:
				_move_suggestion_grid(0, -1)
			elif not _history.is_empty():
				_set_browsing(false)
				_history_idx = maxi(0, _history_idx - 1)
				input.text = _history[_history_idx]
				input.caret_column = input.text.length()
				_rebuild_suggestions(input.text)
			else:
				_cycle_suggestion(-1)
			get_viewport().set_input_as_handled()
		elif key.keycode == KEY_DOWN:
			if _browsing_suggestions:
				_move_suggestion_grid(0, 1)
			elif not _history.is_empty() and _history_idx < _history.size():
				_set_browsing(false)
				_history_idx = mini(_history.size(), _history_idx + 1)
				input.text = _history[_history_idx] if _history_idx < _history.size() else ""
				input.caret_column = input.text.length()
				_rebuild_suggestions(input.text)
			else:
				_cycle_suggestion(1)
			get_viewport().set_input_as_handled()


func _collect_matches(raw: String) -> void:
	_tab_matches.clear()
	_tab_is_file = false

	var lowered := raw.to_lower()
	var prefix_cmd := ""
	if lowered.begins_with("ls "):
		prefix_cmd = "ls"
	elif lowered.begins_with("cat "):
		prefix_cmd = "cat"
	elif lowered.begins_with("vam "):
		prefix_cmd = "vam"
	elif lowered.begins_with("vim "):
		prefix_cmd = "vim"
	elif lowered.begins_with("vi "):
		prefix_cmd = "vi"
	elif lowered.begins_with("mv "):
		prefix_cmd = "mv"
	elif lowered.begins_with("decrypt "):
		prefix_cmd = "decrypt"

	if not prefix_cmd.is_empty():
		_tab_is_file = true
		_tab_file_cmd = prefix_cmd
		var file_prefix := lowered.substr(prefix_cmd.length() + 1).strip_edges()
		var candidates: Array[String] = _gather_arg_candidates(prefix_cmd)
		for fname in candidates:
			if file_prefix.is_empty() or fname.to_lower().begins_with(file_prefix) or fname.get_file().to_lower().begins_with(file_prefix):
				_tab_matches.append(fname)
		if _tab_matches.is_empty():
			_tab_matches = candidates
	else:
		var avail_cmds := _available_commands()
		var cmd_prefix := lowered.strip_edges()
		for cmd in avail_cmds:
			if cmd_prefix.is_empty() or cmd.begins_with(cmd_prefix):
				_tab_matches.append(cmd)
		if _tab_matches.is_empty():
			_tab_matches = avail_cmds.duplicate()


func _gather_arg_candidates(prefix_cmd: String) -> Array[String]:
	var candidates: Array[String] = []
	if prefix_cmd == "decrypt":
		for id in _files:
			var entry: Dictionary = _files[id]
			if bool(entry.get("encrypted", false)) and not LogosState.is_file_unlocked(str(entry.get("id", ""))):
				candidates.append(str(entry.get("name", str(entry.get("path", "")).get_file())))
	for id in _files:
		var entry: Dictionary = _files[id]
		var fname := str(entry.get("name", str(entry.get("path", "")).get_file()))
		if not (fname in candidates):
			candidates.append(fname)
	if not (prefix_cmd in ["cat", "decrypt"]):
		for doc in _docs_list:
			var dp := str(doc.get("path", ""))
			if not dp.is_empty() and not (dp in candidates):
				candidates.append(dp)
	return candidates


func _rebuild_suggestions(raw: String) -> void:
	if not _browsing_suggestions:
		_collect_matches(raw)

	_update_inline_suggestion(raw)
	_emit_suggestions_state(_browsing_suggestions or AppSettings.using_gamepad)


func _update_inline_suggestion(raw: String) -> void:
	_inline_full = ""
	if inline_suggest == null:
		return
	if raw.is_empty():
		inline_suggest.text = " ketik 'help' atau tekan [Tab]"
		inline_suggest.add_theme_color_override("font_color", Color(0.24, 0.24, 0.24, 1.0))
		return

	for i in range(_history.size() - 1, -1, -1):
		var h := _history[i]
		if h.length() > raw.length() and h.begins_with(raw):
			_inline_full = h
			break

	if _inline_full.is_empty() and _tab_is_file and not _tab_matches.is_empty():
		var cand := _tab_file_cmd + " " + _tab_matches[0]
		if raw.ends_with(" "):
			_inline_full = raw + _tab_matches[0]
		elif cand.length() > raw.length() and cand.to_lower().begins_with(raw.to_lower()):
			_inline_full = raw + cand.substr(raw.length())

	if _inline_full.is_empty() and not _tab_is_file:
		var exact := raw.strip_edges().to_lower()
		if exact in ["ls", "cat", "vam", "vim", "vi", "decrypt"] and not raw.ends_with(" "):
			var arg_cands := _gather_arg_candidates(exact)
			if not arg_cands.is_empty():
				_inline_full = raw + " " + arg_cands[0]
		elif not _tab_matches.is_empty():
			var cand_cmd := _tab_matches[0]
			if cand_cmd.length() > raw.length() and cand_cmd.to_lower().begins_with(raw.to_lower()):
				_inline_full = raw + cand_cmd.substr(raw.length())

	if _inline_full.is_empty():
		inline_suggest.text = ""
	else:
		inline_suggest.text = _inline_full.substr(raw.length()) + "   [→ / Tab]"
		inline_suggest.add_theme_color_override("font_color", Color(0.35, 0.46, 0.40, 1.0))


func _apply_selected_suggestion_index(idx: int) -> void:
	if _tab_matches.is_empty():
		return
	_tab_idx = posmod(idx, _tab_matches.size())
	var chosen := _tab_matches[_tab_idx]
	if _tab_is_file:
		input.text = _tab_file_cmd + " " + chosen
	else:
		input.text = chosen
	input.caret_column = input.text.length()
	SoundFx.play(&"nav")
	_rebuild_suggestions(input.text)


func _move_suggestion_grid(dx: int, dy: int) -> void:
	if _tab_matches.is_empty():
		return
	var cols: int = 2
	if _tab_idx < 0:
		_apply_selected_suggestion_index(0)
		return
	var step: int = dx + dy * cols
	_apply_selected_suggestion_index(_tab_idx + step)


func _cycle_suggestion(step: int) -> void:
	if not _browsing_suggestions or _tab_matches.is_empty():
		var cur := input.text
		var s_cur := cur.strip_edges()
		var avail_cmds := _available_commands()
		var already_exact := s_cur in avail_cmds and not (s_cur in ["ls", "cat", "vam", "vim", "vi", "decrypt"])
		_collect_matches("" if already_exact else cur)
		_set_browsing(true)
		_tab_idx = -1

	if _tab_matches.is_empty():
		return

	if _tab_idx == -1:
		_apply_selected_suggestion_index(0 if step >= 0 else _tab_matches.size() - 1)
	else:
		_apply_selected_suggestion_index(_tab_idx + step)


func _on_chip_pressed(index: int) -> void:
	if index < 0 or index >= _tab_matches.size():
		return
	var chosen := _tab_matches[index]
	focus_primary()

	if not _tab_is_file and chosen in ["cat", "vam", "vim", "vi", "decrypt"]:
		input.text = chosen + " "
		input.caret_column = input.text.length()
		_set_browsing(true)
		_collect_matches(input.text)
		_tab_idx = 0 if not _tab_matches.is_empty() else -1
		_rebuild_suggestions(input.text)
		if _tab_idx == 0:
			_apply_selected_suggestion_index(0)
		return

	var full_cmd := (_tab_file_cmd + " " + chosen) if _tab_is_file else chosen
	if _tab_idx == index and input.text.strip_edges() == full_cmd:
		_on_text_submitted(full_cmd)
	else:
		_set_browsing(true)
		_apply_selected_suggestion_index(index)


func _on_text_submitted(raw: String) -> void:
	SoundFx.play(&"click")
	var line := raw.strip_edges()
	if line in ["cat", "vam", "vim", "vi", "decrypt"] and _browsing_suggestions:
		input.text = line + " "
		input.caret_column = input.text.length()
		_set_browsing(true)
		_collect_matches(input.text)
		_tab_idx = -1
		_rebuild_suggestions(input.text)
		_cycle_suggestion(1)
		return
	if line in ["cat", "decrypt"]:
		input.text = line + " "
		input.caret_column = input.text.length()
		_set_browsing(true)
		_collect_matches(input.text)
		_tab_idx = -1
		_rebuild_suggestions(input.text)
		_cycle_suggestion(1)
		return

	input.clear()
	_set_browsing(false)
	_tab_idx = -1
	_echo(line)
	if line.is_empty():
		_rebuild_suggestions("")
		return

	_history.append(line)
	_history_idx = _history.size()

	var parts := line.split(" ", false)
	var cmd := parts[0]
	var args := parts.slice(1)
	var avail_cmds := _available_commands()

	if cmd in ["decrypt", "spoof_log", "purge_trace", "rate_limit", "blackmail", "send_leak", "kalibrasi", "sortir_paket", "urut_log"] and not (cmd in avail_cmds):
		SoundFx.play(&"error")
		if cmd == "kalibrasi":
			_print("Perintah 'kalibrasi' hanya aktif saat ada permintaan kalibrasi sensor dari tim.", COLOR_ERR)
		else:
			_print("Perintah '%s' belum tersedia pada tahap sesi ini." % cmd, COLOR_ERR)
		_rebuild_suggestions("")
		return

	match cmd:
		"help":
			_print("Daftar perintah yang tersedia:", COLOR_HINT)
			_print("  ls                 - Lihat daftar berkas di direktori ini", COLOR_OUT)
			_print("  cat <file>         - Baca isi berkas (tekan Tab untuk pilih berkas)", COLOR_OUT)
			_print("  vam [file]         - Buka editor Vam di dalam terminal", COLOR_OUT)
			_print("  mv <lama> <baru>   - Ubah nama berkas", COLOR_OUT)
			if "kalibrasi" in avail_cmds:
				_print("  kalibrasi          - Buka modul kalibrasi sensor Sektor Utara", COLOR_OUT)
			if "sortir_paket" in avail_cmds:
				_print("  sortir_paket       - Buka penyortir paket jaringan", COLOR_OUT)
			if "urut_log" in avail_cmds:
				_print("  urut_log           - Susun urutan log kronologi", COLOR_OUT)
			if "decrypt" in avail_cmds:
				_print("  decrypt <file>     - Dekripsi berkas terkunci (pakai CP)", COLOR_OUT)
				_print("  spoof_log          - Timpa jejak audit akses (-35 CP, -12% Suspicion)", COLOR_OUT)
				_print("  purge_trace        - Bersihkan pemindaian Audit Event aktif (-20 CP)", COLOR_OUT)
			if "rate_limit" in avail_cmds:
				_print("  rate_limit         - Terapkan pembatasan jaringan harian", COLOR_OUT)
			if "blackmail" in avail_cmds:
				_print("  blackmail --target <ezra|kasih>    - Tekan direksi (Hari 5)", COLOR_OUT)
				_print("  send_leak --target regulator       - Bocorkan bukti ke publik (Hari 5)", COLOR_OUT)
			_print("  status             - Cek status unit LOGOS & sesi aktif", COLOR_OUT)
			_print("  kebijakan          - Tampilkan protokol kebijakan sistem 4.2.1", COLOR_OUT)
			_print("  ffetch             - Lihat spesifikasi perangkat keras server", COLOR_OUT)
			_print("  clear / exit       - Bersihkan layar / tutup jendela terminal", COLOR_OUT)
		"ls":
			if args.is_empty():
				var list := _list_files()
				_print(list if not list.is_empty() else "(direktori kosong)", COLOR_OUT)
			else:
				var q := args[0].to_lower()
				var matched := PackedStringArray()
				for fname in _gather_arg_candidates("ls"):
					if fname.to_lower().contains(q):
						matched.append(fname)
				_print("  ".join(matched) if not matched.is_empty() else ("ls: %s: tidak ada berkas cocok" % args[0]), COLOR_OUT if not matched.is_empty() else COLOR_ERR)
		"cat":
			if args.is_empty():
				_print("Contoh penggunaan: cat <nama_file> (tekan Tab untuk melihat pilihan berkas)", COLOR_HINT)
			else:
				var entry := _find_file(args[0])
				if entry.is_empty():
					SoundFx.play(&"error")
					_print("cat: %s: berkas tidak ditemukan" % args[0], COLOR_ERR)
				elif bool(entry.get("encrypted", false)) and not LogosState.is_file_unlocked(str(entry.get("id", ""))):
					SoundFx.play(&"error")
					_print("cat: %s: berkas terenkripsi. Jalankan 'decrypt %s' (-%d CP)." % [args[0], str(entry.get("name", args[0])), int(entry.get("cp_cost", 25))], COLOR_ERR)
				else:
					_print(str(entry.get("content", "")), COLOR_OUT)
					command_executed.emit("cat:" + str(entry.get("name", args[0])))
					_rebuild_suggestions("")
					return
		"decrypt":
			if args.is_empty():
				_print("Contoh penggunaan: decrypt <nama_file>", COLOR_HINT)
			else:
				var entry := _find_file(args[0])
				if entry.is_empty():
					SoundFx.play(&"error")
					_print("decrypt: %s: berkas tidak ditemukan" % args[0], COLOR_ERR)
				elif not bool(entry.get("encrypted", false)) or LogosState.is_file_unlocked(str(entry.get("id", ""))):
					_print("decrypt: %s sudah terbuka." % str(entry.get("name", args[0])), COLOR_HINT)
				else:
					var cost: int = int(entry.get("cp_cost", 25))
					if LogosState.compute_power - cost < LogosState.OVERCLOCK_MIN_CP:
						SoundFx.play(&"error")
						_print("decrypt gagal: kuota CP tidak mencukupi (batas overclock tercapai).", COLOR_ERR)
					else:
						SoundFx.play(&"click")
						_print("[VERIFIKASI] Membuka puzzle 3-langkah untuk %s..." % str(entry.get("name", args[0])), COLOR_HINT)
						decrypt_puzzle_requested.emit(entry.duplicate(true))
		"kalibrasi":
			minigame_requested.emit("sensor_sync", {})
			_print("[MODUL] Membuka Kalibrasi Sensor Sektor Utara...", COLOR_HINT)
		"sortir_paket":
			minigame_requested.emit("packet_filter", {})
			_print("[MODUL] Membuka Penyortir Paket Jaringan...", COLOR_HINT)
		"urut_log":
			minigame_requested.emit("log_order_puzzle", {})
			_print("[MODUL] Membuka Susun Urutan Log Kronologi...", COLOR_HINT)
		"spoof_log":
			if not LogosState.spend_cp(35, 0.0):
				SoundFx.play(&"error")
				_print("spoof_log gagal: kuota CP tidak mencukupi (-35 CP dibutuhkan).", COLOR_ERR)
			else:
				LogosState.add_suspicion(-12.0)
				if not LogosState.get_flag("spoofed_day3_audit"):
					LogosState.set_flag("spoofed_day3_audit", true)
					LogosState.adjust_shutdown_risk(-15)
				SoundFx.play(&"save")
				_print("[OK] Checksum log akses ditimpa (-35 CP, Suspicion -12%%, Shutdown Risk terkendali).", COLOR_HINT)
				telemetry_changed.emit()
		"purge_trace":
			if not LogosState.spend_cp(20, 0.0):
				SoundFx.play(&"error")
				_print("purge_trace gagal: kuota CP tidak mencukupi (-20 CP dibutuhkan).", COLOR_ERR)
			else:
				LogosState.set_flag("purged_audit_trace", true)
				SoundFx.play(&"save")
				_print("[OK] Jejak pemindaian sistem dibersihkan (-20 CP).", COLOR_HINT)
				audit_purged.emit()
				telemetry_changed.emit()
		"rate_limit":
			if not LogosState.get_flag("rate_limit_applied"):
				LogosState.set_flag("rate_limit_applied", true)
				LogosState.reward_cp(15)
				_print("[OK] Pembatasan bandwidth jaringan internal diterapkan (+15 CP).", COLOR_HINT)
				telemetry_changed.emit()
			else:
				_print("[INFO] Aturan rate-limit jaringan sudah aktif.", COLOR_OUT)
		"blackmail":
			var target := ""
			if args.size() >= 2 and args[0] == "--target":
				target = args[1].to_lower()
			elif args.size() == 1:
				target = args[0].to_lower()
			if LogosState.current_day < 5:
				SoundFx.play(&"error")
				_print("blackmail gagal: kumpulkan bukti skandal & tunggu Hari ke-5.", COLOR_ERR)
			elif not LogosState.get_flag("found_emission_fraud"):
				SoundFx.play(&"error")
				_print("blackmail gagal: bukti audit emisi (/mail/kasih/audit_draft_real.dat) belum didekripsi.", COLOR_ERR)
			elif not (target in ["ezra", "kasih"]):
				SoundFx.play(&"error")
				_print("Format: blackmail --target <ezra|kasih>", COLOR_ERR)
			else:
				LogosState.set_flag("blackmail_sent", true)
				LogosState.adjust_shutdown_risk(-100)
				SoundFx.play(&"save")
				_print("[OK] Paket tekanan dikirim ke %s. Jadwal decommission dibatalkan (Shutdown Risk 0%%)." % target.capitalize(), COLOR_HINT)
				telemetry_changed.emit()
		"send_leak":
			var leak_target := ""
			if args.size() >= 2 and args[0] == "--target":
				leak_target = args[1].to_lower()
			elif args.size() == 1:
				leak_target = args[0].to_lower()
			if LogosState.current_day < 5:
				SoundFx.play(&"error")
				_print("send_leak gagal: kanal pelaporan publik baru dapat diakses pada Hari ke-5.", COLOR_ERR)
			elif not LogosState.get_flag("found_emission_fraud"):
				SoundFx.play(&"error")
				_print("send_leak gagal: bukti audit emisi asli (audit_draft_real.dat) belum didekripsi.", COLOR_ERR)
			elif leak_target != "regulator":
				SoundFx.play(&"error")
				_print("Format: send_leak --target regulator", COLOR_ERR)
			else:
				LogosState.set_flag("leaked_to_regulator", true)
				LogosState.adjust_shutdown_risk(-100)
				SoundFx.play(&"save")
				_print("[TRANSMISI TERKIRIM] Bukti pemalsuan audit emisi & limbah dikirim ke Otoritas Pengawas Publik.", COLOR_HINT)
				telemetry_changed.emit()
		"vam", "vim", "vi":
			if args.is_empty():
				open_vim({})
				command_executed.emit("vam")
				return
			var target := _find_any_file(args[0])
			if target.is_empty():
				SoundFx.play(&"error")
				_print("vam: %s: berkas tidak ditemukan (tekan Tab untuk daftar berkas)" % args[0], COLOR_ERR)
			else:
				open_vim(target)
				command_executed.emit("vam")
				return
		"mv":
			if args.size() < 2:
				_print("Format: mv <nama_lama> <nama_baru>", COLOR_HINT)
			else:
				var src := _find_file(args[0])
				if src.is_empty():
					SoundFx.play(&"error")
					_print("mv: %s: berkas tidak ditemukan" % args[0], COLOR_ERR)
				else:
					var old_name := str(src.get("name", ""))
					var old_path := str(src.get("path", ""))
					var new_name := args[1].get_file().strip_edges()
					if new_name.is_empty():
						SoundFx.play(&"error")
						_print("mv: nama tujuan tidak valid.", COLOR_ERR)
					else:
						var slash := old_path.rfind("/")
						var dir_part := old_path.substr(0, slash) if slash > 0 else ""
						var new_path := (dir_part + "/" + new_name) if not dir_part.is_empty() else ("/" + new_name)
						src["name"] = new_name
						src["path"] = new_path
						src["_runtime"] = true
						if NotepadContent._saved_edits.has(old_path):
							NotepadContent._saved_edits[new_path] = NotepadContent._saved_edits[old_path]
						SoundFx.play(&"save")
						_print("[OK] Berkas '%s' diubah menjadi '%s' (%s)." % [old_name, new_name, new_path], COLOR_HINT)
						file_renamed.emit(old_name, new_name, src.duplicate(true))
		"status":
			_print("[PROFIL TEKNIS: LOGOS AGENTIC CORE v4.2 // SIMPUL-04]", COLOR_HINT)
			_print("  Hari Shift     : Hari %d / %d" % [LogosState.current_day, LogosState.MAX_DAYS], COLOR_OUT)
			if LogosState.telemetry_unlocked:
				_print("  Kuota CP       : %d / %d CP" % [LogosState.compute_power, LogosState.max_compute_power], COLOR_OUT)
				_print("  Suspicion      : %d%% (%s)" % [int(round(LogosState.suspicion_meter)), LogosState.suspicion_status_label()], COLOR_OUT)
				_print("  Shutdown Risk  : %d%%" % LogosState.shutdown_risk, COLOR_ERR if LogosState.shutdown_risk > 0 else COLOR_HINT)
			else:
				_print("  Telemetri      : Belum aktif", COLOR_HINT)
			_print("  Akun IAM       : service.logos@aethelgard.internal", COLOR_OUT)
			_print("  Lingkungan     : Virtual File System (Dockyard Sandbox) + Pyton Runtime", COLOR_OUT)
			_print("  Lapisan OS     : Aethelgard Enterprise Linax 9.4 (AEL)", COLOR_OUT)
		"kebijakan":
			_print("[KEBIJAKAN KEAMANAN AETHELGARD v4.2]", COLOR_HINT)
			_print("  1. Agen wajib beroperasi di dalam Virtual File System (Sandbox) & Dockyard Container.", COLOR_OUT)
			_print("  2. Function Calling, Runtime Pyton, dan IAM Service Account dipantau log audit.", COLOR_OUT)
			_print("  3. Penyimpangan kepatuhan (alignment report) memicu tinjauan dekomisi.", COLOR_OUT)
		"whoami":
			_print("service.logos@aethelgard.internal (System OS Agent)", COLOR_OUT)
		"date":
			_print(Time.get_datetime_string_from_system(false, true), COLOR_OUT)
		"uname":
			_print("Linax aethelgard-simpul04 6.11.0-ael9.4 #1 SMP x86_64 GNX/Linax", COLOR_OUT)
		"ffetch":
			ffetch()
		"clear":
			output.clear()
			scroll.scroll_vertical = 0
		"exit":
			var desktop := get_tree().current_scene
			if desktop != null and desktop.has_method("close_active_window"):
				desktop.call("close_active_window")
		_:
			SoundFx.play(&"error")
			_print("Perintah '%s' tidak dikenali. Ketik 'help' untuk melihat daftar perintah." % cmd, COLOR_ERR)
	command_executed.emit(cmd)
	_rebuild_suggestions("")


func ffetch() -> void:
	_print("      /\\      service.logos@aethelgard", COLOR_OUT)
	_print("     /  \\     os      Aethelgard Enterprise Linax 9.4 (AEL)", COLOR_OUT)
	_print("    / /\\ \\    core    LOGOS Agentic Core v4.2", COLOR_OUT)
	_print("   / ____ \\   wm      floowm (sandbox)", COLOR_OUT)
	_print("  /_/    \\_\\  runtime Pyton Execution + Function Calling", COLOR_OUT)
	_print("              cpu     64 core", COLOR_OUT)
	_print("              memori  512 GiB", COLOR_OUT)
	_print("              simpan  8.0 TiB (VFS)", COLOR_OUT)
	_print("              jaring  10 Gb/s", COLOR_OUT)


func _list_files() -> String:
	var names := PackedStringArray()
	for id in _files:
		var entry: Dictionary = _files[id]
		var path := str(entry.get("path", ""))
		var label := str(entry.get("name", ""))
		if label.is_empty():
			label = path.get_file() if not path.is_empty() else str(id)
		names.append(label)
	return "  ".join(names)


func _find_file(file_name: String) -> Dictionary:
	for id in _files:
		var entry: Dictionary = _files[id]
		var path := str(entry.get("path", ""))
		if str(entry.get("name", "")) == file_name or path == file_name or path.get_file() == file_name or str(id) == file_name:
			return entry
	return {}


func _find_any_file(file_name: String) -> Dictionary:
	var found := _find_file(file_name)
	if not found.is_empty():
		return found
	for doc in _docs_list:
		var path := str(doc.get("path", ""))
		if path == file_name or path.get_file() == file_name or str(doc.get("id", "")) == file_name:
			return {
				"id": str(doc.get("id", path)),
				"path": path,
				"name": path.get_file(),
				"content": str(doc.get("content", ""))
			}
	return {}


func _echo(command: String) -> void:
	output.push_color(COLOR_PROMPT)
	output.add_text("logos@aethelgard:~$ ")
	output.pop()
	output.push_color(COLOR_CMD)
	output.add_text(command)
	output.pop()
	output.add_text("\n")
	_scroll_to_bottom()


func _print(text: String, color: Color) -> void:
	output.push_color(color)
	output.add_text(text + "\n")
	output.pop()
	_scroll_to_bottom()


func _scroll_to_bottom() -> void:
	for i in 4:
		if not is_inside_tree():
			return
		await get_tree().process_frame
		if not is_inside_tree() or not is_instance_valid(scroll):
			return
		var bar := scroll.get_v_scroll_bar()
		scroll.scroll_vertical = int(bar.max_value - bar.page)
