class_name AppSettings
extends RefCounted

## Penyimpanan, penerapan, dan pemetaan kontrol Display, Control, dan Sound (user://settings.cfg).

const SETTINGS_PATH := "user://settings.cfg"

const MOUSE_OPEN_MODES := ["single", "double", "right"]
const MOUSE_OPEN_LABELS := ["Klik Sekali", "Double Click", "Klik Kanan"]

static var using_gamepad := false
static var synthetic_depth := 0
static var _suppress_desktop_switch_until_ms := 0

const NAV_SCHEMES := ["arrows", "wasd", "vim"]
const NAV_LABELS := ["Panah (Arrow)", "WASD", "Vim (HJKL)"]

const WM_MODS := ["alt", "ctrl"]
const WM_MOD_LABELS := ["Alt / Super", "Ctrl"]

const OBJECTIVE_KEYS := ["alt_space", "double_shift", "f1"]
const OBJECTIVE_LABELS := ["Alt + Space", "2x Shift", "F1"]

const SENS_PRESETS: Array[float] = [0.75, 1.0, 1.4]
const SENS_LABELS := ["Lambat", "Normal", "Cepat"]

const VOLUME_PRESETS: Array[int] = [0, 25, 50, 75, 100]

const GP_BUTTON_IDS := ["cross", "circle", "square", "triangle", "l1", "r1", "l3", "r3", "start", "select"]
const GP_BUTTON_LABELS := ["X", "O", "Kotak", "Segitiga", "L1", "R1", "L3", "R3", "Start", "Select"]
const GP_BUTTON_CODES := {
	"cross": JOY_BUTTON_A,
	"circle": JOY_BUTTON_B,
	"square": JOY_BUTTON_X,
	"triangle": JOY_BUTTON_Y,
	"l1": JOY_BUTTON_LEFT_SHOULDER,
	"r1": JOY_BUTTON_RIGHT_SHOULDER,
	"l3": JOY_BUTTON_LEFT_STICK,
	"r3": JOY_BUTTON_RIGHT_STICK,
	"start": JOY_BUTTON_START,
	"select": JOY_BUTTON_BACK,
}
const CRT_CONTRASTS := ["soft", "normal", "high"]
const CRT_CONTRAST_LABELS := ["Halus", "Normal", "Tinggi"]
const FONT_SCALES := ["normal", "large"]
const FONT_SCALE_LABELS := ["Normal", "Besar"]
const GP_ACTION_KEYS := ["gp_confirm", "gp_cancel", "gp_tab", "gp_resize", "gp_objective", "gp_hints", "gp_pause"]
const GP_ACTION_DEFAULTS := {
	"gp_confirm": "cross",
	"gp_cancel": "circle",
	"gp_tab": "square",
	"gp_resize": "triangle",
	"gp_objective": "l3",
	"gp_hints": "r3",
	"gp_pause": "start",
}


static func defaults() -> Dictionary:
	return {
		# Display
		"crt_glass": true,
		"fullscreen": false,
		"vsync": true,
		"intro_fast": false,
		# Control
		"mouse_open_mode": "single",
		"nav_scheme": "arrows",
		"wm_modifier": "alt",
		"objective_key": "alt_space",
		"camera_speed": 1.0,
		"auto_focus_terminal": true,
		"show_hints": true,
		# Gamepad
		"gp_confirm": "cross",
		"gp_cancel": "circle",
		"gp_tab": "square",
		"gp_resize": "triangle",
		"gp_objective": "l3",
		"gp_hints": "r3",
		"gp_pause": "start",
		# Sound
		"master_volume": 80,
		"ambient_volume": 75,
		"sfx_volume": 80,
		"typing_sfx": true,
		# Accessibility
		"font_scale": "normal",
		"crt_contrast": "normal",
	}


static func load_all() -> Dictionary:
	var cfg := ConfigFile.new()
	var data := defaults()
	if cfg.load(SETTINGS_PATH) != OK:
		return data

	data["crt_glass"] = bool(cfg.get_value("display", "crt_glass", data["crt_glass"]))
	data["fullscreen"] = bool(cfg.get_value("display", "fullscreen", data["fullscreen"]))
	data["vsync"] = bool(cfg.get_value("display", "vsync", data["vsync"]))
	data["intro_fast"] = bool(cfg.get_value("display", "intro_fast", data["intro_fast"]))

	data["mouse_open_mode"] = str(cfg.get_value("control", "mouse_open_mode", data["mouse_open_mode"]))
	if not (data["mouse_open_mode"] in MOUSE_OPEN_MODES):
		data["mouse_open_mode"] = "single"
	data["nav_scheme"] = str(cfg.get_value("control", "nav_scheme", data["nav_scheme"]))
	if not (data["nav_scheme"] in NAV_SCHEMES):
		data["nav_scheme"] = "arrows"
	data["wm_modifier"] = str(cfg.get_value("control", "wm_modifier", data["wm_modifier"]))
	if not (data["wm_modifier"] in WM_MODS):
		data["wm_modifier"] = "alt"
	data["objective_key"] = str(cfg.get_value("control", "objective_key", data["objective_key"]))
	if not (data["objective_key"] in OBJECTIVE_KEYS):
		data["objective_key"] = "alt_space"
	data["camera_speed"] = float(cfg.get_value("control", "camera_speed", data["camera_speed"]))
	data["auto_focus_terminal"] = bool(cfg.get_value("control", "auto_focus_terminal", data["auto_focus_terminal"]))
	data["show_hints"] = bool(cfg.get_value("control", "show_hints", data["show_hints"]))

	for ak in GP_ACTION_KEYS:
		var bid := str(cfg.get_value("gamepad", ak, data[ak]))
		data[ak] = bid if (bid in GP_BUTTON_IDS) else str(GP_ACTION_DEFAULTS[ak])

	data["master_volume"] = int(cfg.get_value("sound", "master_volume", data["master_volume"]))
	data["ambient_volume"] = int(cfg.get_value("sound", "ambient_volume", data["ambient_volume"]))
	data["sfx_volume"] = int(cfg.get_value("sound", "sfx_volume", data["sfx_volume"]))
	data["typing_sfx"] = bool(cfg.get_value("sound", "typing_sfx", data["typing_sfx"]))
	data["font_scale"] = str(cfg.get_value("accessibility", "font_scale", data["font_scale"]))
	if not (data["font_scale"] in FONT_SCALES):
		data["font_scale"] = "normal"
	data["crt_contrast"] = str(cfg.get_value("accessibility", "crt_contrast", data["crt_contrast"]))
	if not (data["crt_contrast"] in CRT_CONTRASTS):
		data["crt_contrast"] = "normal"
	return data


static func save_all(data: Dictionary) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "schema_version", 5)
	cfg.set_value("display", "crt_glass", bool(data.get("crt_glass", true)))
	cfg.set_value("display", "fullscreen", bool(data.get("fullscreen", false)))
	cfg.set_value("display", "vsync", bool(data.get("vsync", true)))
	cfg.set_value("display", "intro_fast", bool(data.get("intro_fast", false)))

	cfg.set_value("control", "mouse_open_mode", str(data.get("mouse_open_mode", "single")))
	cfg.set_value("control", "nav_scheme", str(data.get("nav_scheme", "arrows")))
	cfg.set_value("control", "wm_modifier", str(data.get("wm_modifier", "alt")))
	cfg.set_value("control", "objective_key", str(data.get("objective_key", "alt_space")))
	cfg.set_value("control", "camera_speed", float(data.get("camera_speed", 1.0)))
	cfg.set_value("control", "auto_focus_terminal", bool(data.get("auto_focus_terminal", true)))
	cfg.set_value("control", "show_hints", bool(data.get("show_hints", true)))

	for ak in GP_ACTION_KEYS:
		cfg.set_value("gamepad", ak, str(data.get(ak, GP_ACTION_DEFAULTS[ak])))

	cfg.set_value("sound", "master_volume", int(data.get("master_volume", 80)))
	cfg.set_value("sound", "ambient_volume", int(data.get("ambient_volume", 75)))
	cfg.set_value("sound", "sfx_volume", int(data.get("sfx_volume", 80)))
	cfg.set_value("sound", "typing_sfx", bool(data.get("typing_sfx", true)))
	cfg.set_value("accessibility", "font_scale", str(data.get("font_scale", "normal")))
	cfg.set_value("accessibility", "crt_contrast", str(data.get("crt_contrast", "normal")))
	cfg.save(SETTINGS_PATH)


static func apply_to_scene(post_overlay: ColorRect) -> Dictionary:
	var data := load_all()
	var want_fullscreen := bool(data["fullscreen"])
	var current_mode := DisplayServer.window_get_mode()
	var is_fullscreen := (
		current_mode == DisplayServer.WINDOW_MODE_FULLSCREEN or
		current_mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	)
	if want_fullscreen and not is_fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif not want_fullscreen and is_fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)

	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if bool(data["vsync"]) else DisplayServer.VSYNC_DISABLED
	)

	if post_overlay != null:
		post_overlay.visible = bool(data.get("crt_glass", true))
		var smat := post_overlay.material as ShaderMaterial
		if smat != null:
			match str(data.get("crt_contrast", "normal")):
				"soft":
					smat.set_shader_parameter("scanline_alpha", 0.065)
					smat.set_shader_parameter("grille_strength", 0.04)
					smat.set_shader_parameter("vignette_strength", 0.22)
					smat.set_shader_parameter("bloom_strength", 0.14)
				"high":
					smat.set_shader_parameter("scanline_alpha", 0.20)
					smat.set_shader_parameter("grille_strength", 0.13)
					smat.set_shader_parameter("vignette_strength", 0.42)
					smat.set_shader_parameter("bloom_strength", 0.30)
				_:
					smat.set_shader_parameter("scanline_alpha", 0.135)
					smat.set_shader_parameter("grille_strength", 0.085)
					smat.set_shader_parameter("vignette_strength", 0.32)
					smat.set_shader_parameter("bloom_strength", 0.22)

	var base_theme := ResourceLoader.load("res://assets/themes/atropos_theme.tres") as Theme
	if base_theme != null:
		base_theme.default_font_size = 17 if str(data.get("font_scale", "normal")) == "large" else 15

	var master_pct := clampf(float(data.get("master_volume", 80)) / 100.0, 0.0, 1.0)
	if AudioServer.get_bus_count() > 0:
		AudioServer.set_bus_mute(0, master_pct <= 0.001)
		AudioServer.set_bus_volume_db(0, linear_to_db(maxf(master_pct, 0.001)))

	SoundFx.sync_from_settings(data)
	return data


static func parse_synthetic_event(event: InputEvent) -> void:
	synthetic_depth += 1
	_suppress_desktop_switch_until_ms = Time.get_ticks_msec() + 500
	if event != null:
		event.set_meta(&"from_gamepad", true)
	Input.parse_input_event(event)
	synthetic_depth = maxi(0, synthetic_depth - 1)


static func detect_input_device(event: InputEvent) -> int:
	if event == null or synthetic_depth > 0 or bool(event.get_meta(&"from_gamepad", false)):
		return 0
	var now_ms := Time.get_ticks_msec()
	if event is InputEventJoypadButton:
		if (event as InputEventJoypadButton).pressed:
			_suppress_desktop_switch_until_ms = now_ms + 500
			if not using_gamepad:
				using_gamepad = true
				return 1
		return 0
	if event is InputEventJoypadMotion:
		if absf((event as InputEventJoypadMotion).axis_value) > 0.35:
			_suppress_desktop_switch_until_ms = now_ms + 500
			if not using_gamepad:
				using_gamepad = true
				return 1
		return 0
	if now_ms < _suppress_desktop_switch_until_ms:
		return 0
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo:
			if using_gamepad:
				using_gamepad = false
				return -1
		return 0
	if event is InputEventMouseButton:
		if (event as InputEventMouseButton).pressed:
			if using_gamepad:
				using_gamepad = false
				return -1
		return 0
	if event is InputEventMouseMotion:
		if (event as InputEventMouseMotion).relative.length() >= 18.0:
			if using_gamepad:
				using_gamepad = false
				return -1
	return 0


static func gp_button_code(data: Dictionary, action_key: String) -> int:
	var bid := str(data.get(action_key, GP_ACTION_DEFAULTS.get(action_key, "cross")))
	return int(GP_BUTTON_CODES.get(bid, JOY_BUTTON_A))


static func gp_button_label(data: Dictionary, action_key: String) -> String:
	var bid := str(data.get(action_key, GP_ACTION_DEFAULTS.get(action_key, "cross")))
	return label_of(GP_BUTTON_IDS, GP_BUTTON_LABELS, bid)


static func gp_id_from_joy_button(joy_btn: int) -> String:
	for bid in GP_BUTTON_CODES:
		if int(GP_BUTTON_CODES[bid]) == joy_btn:
			return str(bid)
	return ""


static func gp_action_for(data: Dictionary, joy_btn: int) -> String:
	for ak in GP_ACTION_KEYS:
		if gp_button_code(data, ak) == joy_btn:
			return ak
	return ""


static func build_desktop_gamepad_hint(data: Dictionary) -> String:
	var c_lbl := gp_button_label(data, "gp_confirm")
	var b_lbl := gp_button_label(data, "gp_cancel")
	var t_lbl := gp_button_label(data, "gp_tab")
	var r_lbl := gp_button_label(data, "gp_resize")
	var o_lbl := gp_button_label(data, "gp_objective")
	var hints_lbl := gp_button_label(data, "gp_hints")
	var p_lbl := gp_button_label(data, "gp_pause")
	return "[ KONTROL GAMEPAD ]\nL-Stick     Kursor Mouse\nR-Stick     Geser Kamera\nD-Pad       Navigasi\n%-10s  Klik Kiri / Enter\n%-10s  Klik Kanan / Undur / Tutup\n%-10s  Tab / Ganti Panel\n%-10s  Enter / Tahan+D-Pad Ukuran\nL1 / R1     Pindah Fokus Jendela\nL1 + R1     Zoom In\nL2 / R2     Atas / Bawah\nL2 + R2     Zoom Out\n%-10s  Misi / Petunjuk\n%-10s  Jeda Permainan" % [
		c_lbl, b_lbl, t_lbl, r_lbl, "%s / %s" % [o_lbl, hints_lbl], p_lbl
	]


static func build_menu_gamepad_hint(data: Dictionary) -> String:
	return "[ KONTROL GAMEPAD ]\nD-Pad / L-Stick  Navigasi\nL2 / R2          Atas / Bawah\n%-15s  Enter / Klik\n%-15s  Undur / Kembali\n%-15s  Tab / Hapus" % [
		gp_button_label(data, "gp_confirm"),
		gp_button_label(data, "gp_cancel"),
		gp_button_label(data, "gp_tab")
	]


static func nav_dir(keycode: int, scheme: String) -> Vector2i:
	if keycode == KEY_UP:
		return Vector2i(0, -1)
	if keycode == KEY_DOWN:
		return Vector2i(0, 1)
	if keycode == KEY_LEFT:
		return Vector2i(-1, 0)
	if keycode == KEY_RIGHT:
		return Vector2i(1, 0)
	if scheme == "wasd":
		if keycode == KEY_W:
			return Vector2i(0, -1)
		if keycode == KEY_S:
			return Vector2i(0, 1)
		if keycode == KEY_A:
			return Vector2i(-1, 0)
		if keycode == KEY_D:
			return Vector2i(1, 0)
	elif scheme == "vim":
		if keycode == KEY_K:
			return Vector2i(0, -1)
		if keycode == KEY_J:
			return Vector2i(0, 1)
		if keycode == KEY_H:
			return Vector2i(-1, 0)
		if keycode == KEY_L:
			return Vector2i(1, 0)
	return Vector2i.ZERO


static func is_wm_mod(event: InputEventWithModifiers, wm_mod: String) -> bool:
	if wm_mod == "ctrl":
		return event.ctrl_pressed
	return event.alt_pressed or event.meta_pressed


static func label_of(values: Array, labels: Array, current: String) -> String:
	var idx := values.find(current)
	return str(labels[idx]) if idx >= 0 and idx < labels.size() else str(labels[0])


static func sensitivity_label(value: float) -> String:
	for i in SENS_PRESETS.size():
		if is_equal_approx(SENS_PRESETS[i], value):
			return SENS_LABELS[i]
	return "Normal"
