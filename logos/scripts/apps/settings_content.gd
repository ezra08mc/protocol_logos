class_name SettingsContent
extends Control

## Terminal pengaturan terpadu (Display, Control, Sound) untuk MainMenu & Dashboard.
## - Tab melompat antar kategori [DISPLAY] / [CONTROL] / [SOUND] (atau Yes/No di popup).
## - Saat confirm_on_apply = true (Dashboard), perubahan tertunda hingga [Space] -> popup Yes/No.

signal settings_applied(data: Dictionary)
signal back_requested

const COLOR_LOG_OUT := Color("#a6a6a6")
const COLOR_LOG_HINT := Color("#6b8e78")
const COLOR_LOG_WARN := Color("#d4b46a")

const ITEMS := [
	{"type": "section", "title": "[ DISPLAY ]"},
	{"type": "option", "key": "crt_glass", "label": "kaca_crt"},
	{"type": "option", "key": "fullscreen", "label": "mode_layar"},
	{"type": "option", "key": "vsync", "label": "vsync"},
	{"type": "option", "key": "intro_fast", "label": "kecepatan_intro"},
	{"type": "section", "title": "[ CONTROL ]"},
	{"type": "option", "key": "mouse_open_mode", "label": "aksi_buka_mouse"},
	{"type": "option", "key": "nav_scheme", "label": "skema_navigasi"},
	{"type": "option", "key": "wm_modifier", "label": "pengubah_wm"},
	{"type": "option", "key": "objective_key", "label": "tombol_objektif"},
	{"type": "option", "key": "camera_speed", "label": "kepekaan_kamera"},
	{"type": "option", "key": "auto_focus_terminal", "label": "fokus_otomatis"},
	{"type": "option", "key": "show_hints", "label": "tampil_petunjuk"},
	{"type": "section", "title": "[ GAMEPAD ]"},
	{"type": "option", "key": "gp_confirm", "label": "gp_klik_enter"},
	{"type": "option", "key": "gp_cancel", "label": "gp_undur_tutup"},
	{"type": "option", "key": "gp_tab", "label": "gp_tab_panel"},
	{"type": "option", "key": "gp_resize", "label": "gp_ubah_ukuran"},
	{"type": "option", "key": "gp_objective", "label": "gp_misi_obj"},
	{"type": "option", "key": "gp_hints", "label": "gp_petunjuk"},
	{"type": "option", "key": "gp_pause", "label": "gp_jeda_game"},
	{"type": "option", "key": "gp_reset", "label": "reset_gamepad"},
	{"type": "section", "title": "[ SOUND ]"},
	{"type": "option", "key": "master_volume", "label": "volume_utama"},
	{"type": "option", "key": "ambient_volume", "label": "volume_ambient"},
	{"type": "option", "key": "sfx_volume", "label": "volume_efek"},
	{"type": "option", "key": "typing_sfx", "label": "suara_ketikan"},
	{"type": "section", "title": "[ AKSESIBILITAS ]"},
	{"type": "option", "key": "font_scale", "label": "ukuran_font"},
	{"type": "option", "key": "crt_contrast", "label": "kontras_crt"},
	{"type": "section", "title": ""},
	{"type": "option", "key": "back", "label": "kembali"},
]

@export var confirm_on_apply := false

@onready var options_scroll: ScrollContainer = %OptionsScroll
@onready var options_list: VBoxContainer = %OptionsList
@onready var settings_log: RichTextLabel = %SettingsLog
@onready var settings_hint: Label = %SettingsHint
@onready var apply_button: Button = %ApplyButton
@onready var confirm_popup: ColorRect = %ConfirmPopup
@onready var yes_button: Button = %YesButton
@onready var no_button: Button = %NoButton

var _saved_settings: Dictionary = {}
var _draft_settings: Dictionary = {}
var _option_keys: Array[String] = []
var _option_rows: Array[Button] = []
var _section_starts: Array[int] = []
var _selected_index := 0
var _input_active := true
var _has_pending := false
var _popup_open := false
var _popup_choice := 0 # 0 = Yes, 1 = No
var _capturing_action := ""


func _ready() -> void:
	_saved_settings = AppSettings.load_all()
	_draft_settings = _saved_settings.duplicate(true)
	_build_rows()
	apply_button.pressed.connect(func() -> void:
		SoundFx.play(&"click")
		_request_apply_popup()
	)
	yes_button.pressed.connect(func() -> void: _resolve_popup(true))
	no_button.pressed.connect(func() -> void: _resolve_popup(false))
	_sync_confirm_ui()
	_log("Konfigurasi siap. ↑↓ pilih · Tab lompat kategori · Enter/→ ubah.", COLOR_LOG_HINT)


func set_confirm_on_apply(value: bool) -> void:
	confirm_on_apply = value
	if is_node_ready():
		_sync_confirm_ui()


func _sync_confirm_ui() -> void:
	apply_button.visible = confirm_on_apply
	if confirm_on_apply:
		settings_hint.text = "↑↓ pilih · tab kategori · enter/→ ubah · space terapkan · ← kembali"
	else:
		settings_hint.text = "↑↓ / scroll pilih · tab kategori · enter/→ ubah · ← kembali"


func set_input_active(active: bool) -> void:
	_input_active = active
	if active:
		call_deferred("_ensure_selected_visible")


func reload_from_disk() -> void:
	_saved_settings = AppSettings.load_all()
	_draft_settings = _saved_settings.duplicate(true)
	_has_pending = false
	_refresh_rows()


func focus_primary() -> void:
	_input_active = true


func is_capturing_gamepad() -> bool:
	return not _capturing_action.is_empty()


func capture_joypad_button(btn_index: int) -> bool:
	if _capturing_action.is_empty():
		return false
	var bid := AppSettings.gp_id_from_joy_button(btn_index)
	if bid.is_empty():
		SoundFx.play(&"error")
		_log("> Tombol gamepad tersebut tidak dapat dipetakan. Gunakan tombol utama/shoulder/stick/start/select.", COLOR_LOG_WARN)
		return true
	var action_key := _capturing_action
	_capturing_action = ""
	_assign_gamepad_button(action_key, bid)
	SoundFx.play(&"click")
	call_deferred("_ensure_selected_visible")
	return true


func _build_rows() -> void:
	for child in options_list.get_children():
		child.queue_free()
	_option_keys.clear()
	_option_rows.clear()
	_section_starts.clear()

	for item in ITEMS:
		if item["type"] == "section":
			_section_starts.append(_option_rows.size())
			var sec_title := str(item["title"])
			var hdr_wrap := MarginContainer.new()
			hdr_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hdr_wrap.add_theme_constant_override("margin_top", 8 if not _option_rows.is_empty() else 0)
			if sec_title.is_empty():
				var sep := ColorRect.new()
				sep.custom_minimum_size = Vector2(0.0, 1.0)
				sep.color = Color(0.18, 0.18, 0.18, 1.0)
				sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
				hdr_wrap.add_child(sep)
			else:
				var hdr := Label.new()
				hdr.text = sec_title
				hdr.theme_type_variation = &"MicroBright"
				hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
				hdr_wrap.add_child(hdr)
			options_list.add_child(hdr_wrap)
			continue

		var option_idx := _option_rows.size()
		var row := Button.new()
		row.custom_minimum_size = Vector2(0.0, 34.0)
		row.focus_mode = Control.FOCUS_NONE
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		row.toggle_mode = true
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.theme_type_variation = &"DockButton"
		row.pressed.connect(_on_row_pressed.bind(option_idx))
		row.mouse_entered.connect(_on_row_hovered.bind(option_idx))
		options_list.add_child(row)
		_option_keys.append(item["key"])
		_option_rows.append(row)

	_refresh_rows()


func _refresh_rows() -> void:
	for i in _option_keys.size():
		var key: String = _option_keys[i]
		var selected := i == _selected_index
		var dirty: bool = confirm_on_apply and key != "back" and (_draft_settings.get(key) != _saved_settings.get(key))
		var cursor := " > " if selected else "   "
		var mark := "*" if dirty else ""
		var line := ""
		match key:
			"crt_glass":
				line = "kaca_crt         : [ %s ]%s" % ["Aktif" if bool(_draft_settings.get("crt_glass", true)) else "Nonaktif", mark]
			"fullscreen":
				line = "mode_layar       : [ %s ]%s" % ["Layar Penuh" if bool(_draft_settings.get("fullscreen", false)) else "Jendela", mark]
			"vsync":
				line = "vsync            : [ %s ]%s" % ["Aktif" if bool(_draft_settings.get("vsync", true)) else "Nonaktif", mark]
			"intro_fast":
				line = "kecepatan_intro  : [ %s ]%s" % ["Cepat" if bool(_draft_settings.get("intro_fast", false)) else "Normal", mark]
			"mouse_open_mode":
				line = "aksi_buka_mouse  : [ %s ]%s" % [AppSettings.label_of(AppSettings.MOUSE_OPEN_MODES, AppSettings.MOUSE_OPEN_LABELS, str(_draft_settings.get("mouse_open_mode", "single"))), mark]
			"nav_scheme":
				line = "skema_navigasi   : [ %s ]%s" % [AppSettings.label_of(AppSettings.NAV_SCHEMES, AppSettings.NAV_LABELS, str(_draft_settings.get("nav_scheme", "arrows"))), mark]
			"wm_modifier":
				line = "pengubah_wm      : [ %s ]%s" % [AppSettings.label_of(AppSettings.WM_MODS, AppSettings.WM_MOD_LABELS, str(_draft_settings.get("wm_modifier", "alt"))), mark]
			"objective_key":
				line = "tombol_objektif  : [ %s ]%s" % [AppSettings.label_of(AppSettings.OBJECTIVE_KEYS, AppSettings.OBJECTIVE_LABELS, str(_draft_settings.get("objective_key", "alt_space"))), mark]
			"camera_speed":
				line = "kepekaan_kamera  : [ %s ]%s" % [AppSettings.sensitivity_label(float(_draft_settings.get("camera_speed", 1.0))), mark]
			"auto_focus_terminal":
				line = "fokus_otomatis   : [ %s ]%s" % ["Aktif" if bool(_draft_settings.get("auto_focus_terminal", true)) else "Nonaktif", mark]
			"show_hints":
				line = "tampil_petunjuk  : [ %s ]%s" % ["Tampil" if bool(_draft_settings.get("show_hints", true)) else "Sembunyi", mark]
			"gp_confirm":
				line = _fmt_gp_row("gp_klik_enter    ", key, mark)
			"gp_cancel":
				line = _fmt_gp_row("gp_undur_tutup   ", key, mark)
			"gp_tab":
				line = _fmt_gp_row("gp_tab_panel     ", key, mark)
			"gp_resize":
				line = _fmt_gp_row("gp_ubah_ukuran   ", key, mark)
			"gp_objective":
				line = _fmt_gp_row("gp_misi_obj      ", key, mark)
			"gp_hints":
				line = _fmt_gp_row("gp_petunjuk      ", key, mark)
			"gp_pause":
				line = _fmt_gp_row("gp_jeda_game     ", key, mark)
			"gp_reset":
				line = "reset_gamepad    : [ Kembalikan Default ]"
			"master_volume":
				line = "volume_utama     : [ %d%% ]%s" % [int(_draft_settings.get("master_volume", 80)), mark]
			"ambient_volume":
				line = "volume_ambient   : [ %d%% ]%s" % [int(_draft_settings.get("ambient_volume", 75)), mark]
			"sfx_volume":
				line = "volume_efek      : [ %d%% ]%s" % [int(_draft_settings.get("sfx_volume", 80)), mark]
			"typing_sfx":
				line = "suara_ketikan    : [ %s ]%s" % ["Aktif" if bool(_draft_settings.get("typing_sfx", true)) else "Nonaktif", mark]
			"font_scale":
				line = "ukuran_font      : [ %s ]%s" % [AppSettings.label_of(AppSettings.FONT_SCALES, AppSettings.FONT_SCALE_LABELS, str(_draft_settings.get("font_scale", "normal"))), mark]
			"crt_contrast":
				line = "kontras_crt      : [ %s ]%s" % [AppSettings.label_of(AppSettings.CRT_CONTRASTS, AppSettings.CRT_CONTRAST_LABELS, str(_draft_settings.get("crt_contrast", "normal"))), mark]
			"back":
				line = "<-- kembali"
		_option_rows[i].text = cursor + line
		_option_rows[i].set_pressed_no_signal(selected)


func _fmt_gp_row(prefix_lbl: String, action_key: String, mark: String) -> String:
	if _capturing_action == action_key:
		return "%s: [ Tekan tombol... (Esc batal) ]%s" % [prefix_lbl, mark]
	return "%s: [ %s ]%s" % [prefix_lbl, AppSettings.gp_button_label(_draft_settings, action_key), mark]


func _assign_gamepad_button(action_key: String, new_bid: String) -> void:
	var old_bid := str(_draft_settings.get(action_key, AppSettings.GP_ACTION_DEFAULTS.get(action_key, "cross")))
	var swapped_with := ""
	for other_key in AppSettings.GP_ACTION_KEYS:
		if other_key != action_key and str(_draft_settings.get(other_key, "")) == new_bid:
			_draft_settings[other_key] = old_bid
			swapped_with = other_key
			break
	_draft_settings[action_key] = new_bid
	var lbl := AppSettings.label_of(AppSettings.GP_BUTTON_IDS, AppSettings.GP_BUTTON_LABELS, new_bid)
	var log_msg := "set %s = %s" % [action_key, lbl]
	if not swapped_with.is_empty():
		log_msg += " (tukar dengan %s)" % swapped_with
	_has_pending = _draft_settings != _saved_settings
	if confirm_on_apply:
		_log("> " + log_msg + " (tekan [Space] untuk terapkan)", COLOR_LOG_WARN)
	else:
		_apply_and_save()
		_log("> " + log_msg + " (disimpan)", COLOR_LOG_OUT)
	_refresh_rows()


func _ensure_selected_visible() -> void:
	if _selected_index >= 0 and _selected_index < _option_rows.size():
		options_scroll.ensure_control_visible(_option_rows[_selected_index])


func _jump_next_section(step: int) -> void:
	if _section_starts.is_empty():
		return
	var cur_sec := 0
	for s in _section_starts.size():
		if _selected_index >= _section_starts[s]:
			cur_sec = s
	var next_sec := (cur_sec + step + _section_starts.size()) % _section_starts.size()
	_selected_index = clampi(_section_starts[next_sec], 0, _option_keys.size() - 1)
	_refresh_rows()
	_ensure_selected_visible()


func _on_row_hovered(index: int) -> void:
	if not _input_active or _popup_open:
		return
	if _selected_index != index:
		SoundFx.play(&"nav")
	_selected_index = index
	_refresh_rows()


func _on_row_pressed(index: int) -> void:
	if not _input_active or _popup_open:
		return
	SoundFx.play(&"click")
	_selected_index = index
	_activate_option(index, false)


func _activate_option(index: int, cycle_only: bool = false) -> void:
	if index < 0 or index >= _option_keys.size():
		return
	var key := _option_keys[index]
	var log_msg := ""
	match key:
		"crt_glass":
			_draft_settings["crt_glass"] = not bool(_draft_settings.get("crt_glass", true))
			log_msg = "set kaca_crt = %s" % ("Aktif" if _draft_settings["crt_glass"] else "Nonaktif")
		"fullscreen":
			_draft_settings["fullscreen"] = not bool(_draft_settings.get("fullscreen", false))
			log_msg = "set mode_layar = %s" % ("Layar Penuh" if _draft_settings["fullscreen"] else "Jendela")
		"vsync":
			_draft_settings["vsync"] = not bool(_draft_settings.get("vsync", true))
			log_msg = "set vsync = %s" % ("Aktif" if _draft_settings["vsync"] else "Nonaktif")
		"intro_fast":
			_draft_settings["intro_fast"] = not bool(_draft_settings.get("intro_fast", false))
			log_msg = "set kecepatan_intro = %s" % ("Cepat" if _draft_settings["intro_fast"] else "Normal")
		"mouse_open_mode":
			var next_mo := _cycle_str(AppSettings.MOUSE_OPEN_MODES, str(_draft_settings.get("mouse_open_mode", "single")))
			_draft_settings["mouse_open_mode"] = next_mo
			log_msg = "set aksi_buka_mouse = %s" % AppSettings.label_of(AppSettings.MOUSE_OPEN_MODES, AppSettings.MOUSE_OPEN_LABELS, next_mo)
		"nav_scheme":
			var next_ns := _cycle_str(AppSettings.NAV_SCHEMES, str(_draft_settings.get("nav_scheme", "arrows")))
			_draft_settings["nav_scheme"] = next_ns
			log_msg = "set skema_navigasi = %s" % AppSettings.label_of(AppSettings.NAV_SCHEMES, AppSettings.NAV_LABELS, next_ns)
		"wm_modifier":
			var next_wm := _cycle_str(AppSettings.WM_MODS, str(_draft_settings.get("wm_modifier", "alt")))
			_draft_settings["wm_modifier"] = next_wm
			log_msg = "set pengubah_wm = %s" % AppSettings.label_of(AppSettings.WM_MODS, AppSettings.WM_MOD_LABELS, next_wm)
		"objective_key":
			var next_ok := _cycle_str(AppSettings.OBJECTIVE_KEYS, str(_draft_settings.get("objective_key", "alt_space")))
			_draft_settings["objective_key"] = next_ok
			log_msg = "set tombol_objektif = %s" % AppSettings.label_of(AppSettings.OBJECTIVE_KEYS, AppSettings.OBJECTIVE_LABELS, next_ok)
		"camera_speed":
			var next_s := _cycle_float(AppSettings.SENS_PRESETS, float(_draft_settings.get("camera_speed", 1.0)))
			_draft_settings["camera_speed"] = next_s
			log_msg = "set kepekaan_kamera = %s" % AppSettings.sensitivity_label(next_s)
		"auto_focus_terminal":
			_draft_settings["auto_focus_terminal"] = not bool(_draft_settings.get("auto_focus_terminal", true))
			log_msg = "set fokus_otomatis = %s" % ("Aktif" if _draft_settings["auto_focus_terminal"] else "Nonaktif")
		"show_hints":
			_draft_settings["show_hints"] = not bool(_draft_settings.get("show_hints", true))
			log_msg = "set tampil_petunjuk = %s" % ("Tampil" if _draft_settings["show_hints"] else "Sembunyi")
		"gp_confirm", "gp_cancel", "gp_tab", "gp_resize", "gp_objective", "gp_hints", "gp_pause":
			if cycle_only:
				var next_bid := _cycle_str(AppSettings.GP_BUTTON_IDS, str(_draft_settings.get(key, AppSettings.GP_ACTION_DEFAULTS[key])))
				_assign_gamepad_button(key, next_bid)
			else:
				_capturing_action = key
				_refresh_rows()
				_log("> Tekan tombol gamepad baru untuk %s (atau Esc untuk batal)..." % key, COLOR_LOG_WARN)
			return
		"gp_reset":
			for ak in AppSettings.GP_ACTION_KEYS:
				_draft_settings[ak] = AppSettings.GP_ACTION_DEFAULTS[ak]
			log_msg = "reset kontrol gamepad ke default"
		"master_volume":
			var next_mv := _cycle_int(AppSettings.VOLUME_PRESETS, int(_draft_settings.get("master_volume", 80)))
			_draft_settings["master_volume"] = next_mv
			log_msg = "set volume_utama = %d%%" % next_mv
		"ambient_volume":
			var next_av := _cycle_int(AppSettings.VOLUME_PRESETS, int(_draft_settings.get("ambient_volume", 75)))
			_draft_settings["ambient_volume"] = next_av
			log_msg = "set volume_ambient = %d%%" % next_av
		"sfx_volume":
			var next_sv := _cycle_int(AppSettings.VOLUME_PRESETS, int(_draft_settings.get("sfx_volume", 80)))
			_draft_settings["sfx_volume"] = next_sv
			log_msg = "set volume_efek = %d%%" % next_sv
		"typing_sfx":
			_draft_settings["typing_sfx"] = not bool(_draft_settings.get("typing_sfx", true))
			log_msg = "set suara_ketikan = %s" % ("Aktif" if _draft_settings["typing_sfx"] else "Nonaktif")
		"font_scale":
			var next_fs := _cycle_str(AppSettings.FONT_SCALES, str(_draft_settings.get("font_scale", "normal")))
			_draft_settings["font_scale"] = next_fs
			log_msg = "set ukuran_font = %s" % AppSettings.label_of(AppSettings.FONT_SCALES, AppSettings.FONT_SCALE_LABELS, next_fs)
		"crt_contrast":
			var next_cc := _cycle_str(AppSettings.CRT_CONTRASTS, str(_draft_settings.get("crt_contrast", "normal")))
			_draft_settings["crt_contrast"] = next_cc
			log_msg = "set kontras_crt = %s" % AppSettings.label_of(AppSettings.CRT_CONTRASTS, AppSettings.CRT_CONTRAST_LABELS, next_cc)
		"back":
			back_requested.emit()
			return

	_has_pending = _draft_settings != _saved_settings
	SoundFx.sync_from_settings(_draft_settings)
	if confirm_on_apply:
		_log("> " + log_msg + " (tekan [Space] untuk terapkan)", COLOR_LOG_WARN)
	else:
		_apply_and_save()
		_log("> " + log_msg + " (disimpan)", COLOR_LOG_OUT)
	_refresh_rows()


func _request_apply_popup() -> void:
	if not confirm_on_apply:
		return
	if not _has_pending:
		_log("> Tidak ada perubahan tertunda.", COLOR_LOG_HINT)
		return
	_popup_open = true
	_popup_choice = 0
	confirm_popup.visible = true
	_refresh_popup_buttons()


func _refresh_popup_buttons() -> void:
	yes_button.text = "> Yes" if _popup_choice == 0 else "  Yes"
	no_button.text = "> No" if _popup_choice == 1 else "  No"
	yes_button.set_pressed_no_signal(_popup_choice == 0)
	no_button.set_pressed_no_signal(_popup_choice == 1)


func _resolve_popup(accepted: bool) -> void:
	_popup_open = false
	confirm_popup.visible = false
	if accepted:
		_apply_and_save()
		_log("> Perubahan diterapkan dan disimpan.", COLOR_LOG_HINT)
	else:
		_draft_settings = _saved_settings.duplicate(true)
		_has_pending = false
		_log("> Perubahan dibatalkan.", COLOR_LOG_OUT)
	_refresh_rows()


func handle_undo() -> bool:
	if _popup_open:
		_resolve_popup(false)
		return true
	return false


func _apply_and_save() -> void:
	_saved_settings = _draft_settings.duplicate(true)
	_has_pending = false
	AppSettings.save_all(_saved_settings)
	settings_applied.emit(_saved_settings)


func _cycle_str(presets: Array, current: String) -> String:
	var idx := presets.find(current)
	return str(presets[(idx + 1) % presets.size()]) if idx >= 0 else str(presets[0])


func _cycle_float(presets: Array[float], current: float) -> float:
	for i in presets.size():
		if is_equal_approx(presets[i], current):
			return presets[(i + 1) % presets.size()]
	return presets[0]


func _cycle_int(presets: Array[int], current: int) -> int:
	for i in presets.size():
		if presets[i] == current:
			return presets[(i + 1) % presets.size()]
	return presets[0]


func _log(text: String, color: Color) -> void:
	settings_log.push_color(color)
	settings_log.add_text(text + "\n")
	settings_log.pop()


func _input(event: InputEvent) -> void:
	if not _input_active or not is_visible_in_tree():
		return
	if not _capturing_action.is_empty():
		if event is InputEventJoypadButton:
			var jb := event as InputEventJoypadButton
			if jb.pressed:
				capture_joypad_button(jb.button_index)
				get_viewport().set_input_as_handled()
			return
		if event is InputEventKey:
			var ck := event as InputEventKey
			if ck.pressed and not ck.echo and ck.keycode in [KEY_ESCAPE, KEY_BACKSPACE]:
				_capturing_action = ""
				_refresh_rows()
				_log("> Perubahan tombol gamepad dibatalkan.", COLOR_LOG_OUT)
				get_viewport().set_input_as_handled()
			return
		return
	if not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	if key.meta_pressed or key.alt_pressed or key.ctrl_pressed:
		return

	if _popup_open:
		match key.keycode:
			KEY_TAB, KEY_LEFT, KEY_RIGHT:
				SoundFx.play(&"nav")
				_popup_choice = 1 - _popup_choice
				_refresh_popup_buttons()
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				SoundFx.play(&"click")
				_resolve_popup(_popup_choice == 0)
			KEY_ESCAPE, KEY_BACKSPACE:
				SoundFx.play(&"click")
				_resolve_popup(false)
			_:
				return
		get_viewport().set_input_as_handled()
		return

	if key.keycode == KEY_TAB:
		SoundFx.play(&"nav")
		_jump_next_section(-1 if key.shift_pressed else 1)
		get_viewport().set_input_as_handled()
		return

	var scheme := str(_draft_settings.get("nav_scheme", "arrows"))
	var dir := AppSettings.nav_dir(key.keycode, scheme)
	if dir.y < 0:
		SoundFx.play(&"nav")
		_selected_index = (_selected_index - 1 + _option_keys.size()) % _option_keys.size()
		_refresh_rows()
		_ensure_selected_visible()
	elif dir.y > 0:
		SoundFx.play(&"nav")
		_selected_index = (_selected_index + 1) % _option_keys.size()
		_refresh_rows()
		_ensure_selected_visible()
	elif dir.x > 0:
		SoundFx.play(&"click")
		_activate_option(_selected_index, true)
	elif key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		SoundFx.play(&"click")
		_activate_option(_selected_index, false)
	elif key.keycode == KEY_SPACE:
		SoundFx.play(&"click")
		if confirm_on_apply:
			_request_apply_popup()
		else:
			_activate_option(_selected_index)
	elif dir.x < 0 or key.keycode in [KEY_BACKSPACE, KEY_ESCAPE]:
		SoundFx.play(&"click")
		back_requested.emit()
	else:
		return
	get_viewport().set_input_as_handled()
