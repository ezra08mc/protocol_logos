class_name MainMenu
extends Control

## Menu utama PROTOCOL: LOGOS:
## - 1/3 kiri: tombol Main (Deploy), Settings, Quit (keyboard + mouse + gamepad).
## - 2/3 kanan: emblem LOGOS ASCII berglitch, Terminal Settings, atau Pemilih Save/Autosave/Game Baru.
## - Deploy: transisi layar gelap -> teks mengetik dari kiri "Shift Hari 1, 18.00" -> DesktopOS.

const DESKTOP_SCENE_PATH := "res://scenes/main/DesktopOS.tscn"
const PROLOGUE_SCENE_PATH := "res://scenes/main/PrologueScreen.tscn"
const CREDITS_PATH := "res://data/credits.txt"
const LOGO_PATH := "res://assets/pixel/ui/logos_logo.png"
const WALLPAPER := preload("res://scripts/main/Background.png")
const GRID_STEP := 32.0

const DEPLOY_MESSAGE_NEW := "Shift Hari 1, 18.00"
const MENU_LABELS := ["MULAI", "PENCAPAIAN", "PENGATURAN", "KREDIT", "KELUAR"]

@onready var deploy_button: Button = %DeployButton
@onready var achievements_button: Button = %AchievementsButton
@onready var settings_button: Button = %SettingsButton
@onready var credits_button: Button = %CreditsButton
@onready var quit_button: Button = %QuitButton
@onready var nav_hint: Label = %NavHint
@onready var gamepad_hint_panel: PanelContainer = %GamepadHintPanel
@onready var gamepad_hint_label: Label = %GamepadHintLabel
@onready var logo_stage: Control = %LogoStage
@onready var glitch_logo: TextureRect = %GlitchLogo
@onready var settings_stage: SettingsContent = %SettingsStage
@onready var deploy_stage: PanelContainer = %DeployStage
@onready var achievements_stage: PanelContainer = %AchievementsStage
@onready var ach_summary_label: Label = %AchSummaryLabel
@onready var ach_back_btn: Button = %AchBackBtn
@onready var ach_tab_ending_btn: Button = %AchTabEndingBtn
@onready var ach_tab_capaian_btn: Button = %AchTabCapaianBtn
@onready var ach_list: VBoxContainer = %AchList
@onready var credits_stage: PanelContainer = %CreditsStage
@onready var cred_back_btn: Button = %CredBackBtn
@onready var credits_body: Label = %CreditsBody
@onready var quit_popup: ColorRect = %QuitPopup
@onready var quit_yes_btn: Button = %QuitYesBtn
@onready var quit_no_btn: Button = %QuitNoBtn
@onready var back_btn: Button = %BackBtn
@onready var new_game_button: Button = %NewGameButton
@onready var deploy_slots_list: VBoxContainer = %DeploySlotsList
@onready var delete_popup: ColorRect = %DeletePopup
@onready var delete_target_label: Label = %DeleteTargetLabel
@onready var delete_yes_btn: Button = %DeleteYesBtn
@onready var delete_no_btn: Button = %DeleteNoBtn
@onready var deploy_overlay: ColorRect = %DeployOverlay
@onready var deploy_text: Label = %DeployText
@onready var crt_overlay: ColorRect = %CrtOverlay

var _menu_buttons: Array[Button] = []
var _menu_index := 0
var _in_settings := false
var _in_deploy := false
var _in_achievements := false
var _in_credits := false
var _ach_tab := 0 # 0 = Ending, 1 = Capaian
var _quit_open := false
var _quit_choice := 0
var _is_deploying := false
var _settings: Dictionary = {}

var _save_entries: Array[Dictionary] = []
var _slot_load_btns: Array[Button] = []
var _slot_del_btns: Array[Button] = []
var _deploy_cursor := 0
var _deploy_on_delete := false
var _delete_open := false
var _delete_choice := 0
var _pending_delete_id := ""
var _stick_nav_cooldown := 0.0


func _ready() -> void:
	_settings = AppSettings.apply_to_scene(crt_overlay)
	SoundFx.set_ambient_mode(&"office")
	glitch_logo.texture = _load_logo_texture()
	_menu_buttons = [deploy_button, achievements_button, settings_button, credits_button, quit_button]

	for i in _menu_buttons.size():
		var btn := _menu_buttons[i]
		btn.pressed.connect(_on_menu_button_pressed.bind(i))
		btn.mouse_entered.connect(_on_menu_button_hovered.bind(i))

	settings_stage.settings_applied.connect(_on_settings_applied)
	settings_stage.back_requested.connect(_show_logo_stage)

	back_btn.pressed.connect(_show_logo_stage)
	ach_back_btn.pressed.connect(_show_logo_stage)
	cred_back_btn.pressed.connect(_show_logo_stage)
	ach_tab_ending_btn.pressed.connect(func() -> void: _switch_ach_tab(0))
	ach_tab_capaian_btn.pressed.connect(func() -> void: _switch_ach_tab(1))
	quit_yes_btn.pressed.connect(func() -> void: _resolve_quit(true))
	quit_no_btn.pressed.connect(func() -> void: _resolve_quit(false))
	new_game_button.pressed.connect(_launch_new_game)
	delete_yes_btn.pressed.connect(func() -> void: _resolve_delete(true))
	delete_no_btn.pressed.connect(func() -> void: _resolve_delete(false))

	_refresh_menu_buttons()
	_show_logo_stage()
	_refresh_hint_mode()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0b0b0b"))
	if WALLPAPER != null:
		var tex_size := WALLPAPER.get_size()
		var scale_factor := maxf(size.x / tex_size.x, size.y / tex_size.y)
		var draw_size := tex_size * scale_factor
		var draw_pos := (size - draw_size) * 0.5
		draw_texture_rect(WALLPAPER, Rect2(draw_pos, draw_size), false, Color(1, 1, 1, 0.25))

	var dot := Color("#171717")
	var x := 0.0
	while x < size.x:
		var y := 0.0
		while y < size.y:
			draw_rect(Rect2(Vector2(x, y), Vector2(1.5, 1.5)), dot)
			y += GRID_STEP
		x += GRID_STEP


func _refresh_menu_buttons() -> void:
	for i in _menu_buttons.size():
		var active := i == _menu_index
		var prefix := "  >  " if active else "     "
		_menu_buttons[i].text = prefix + MENU_LABELS[i]
		_menu_buttons[i].set_pressed_no_signal(active)


func _on_menu_button_hovered(index: int) -> void:
	if _in_settings or _in_deploy or _in_achievements or _in_credits or _quit_open or _is_deploying:
		return
	if _menu_index != index:
		SoundFx.play(&"nav")
	_menu_index = index
	_refresh_menu_buttons()


func _on_menu_button_pressed(index: int) -> void:
	if _is_deploying:
		return
	SoundFx.play(&"click")
	_menu_index = index
	_refresh_menu_buttons()
	_activate_menu_index(index)


func _activate_menu_index(index: int) -> void:
	match index:
		0:
			_open_deploy_stage()
		1:
			_open_achievements_stage()
		2:
			_open_settings()
		3:
			_open_credits_stage()
		4:
			_open_quit_popup()


func _open_settings() -> void:
	_in_settings = true
	_in_deploy = false
	_in_achievements = false
	_in_credits = false
	_menu_index = 2
	_refresh_menu_buttons()
	logo_stage.visible = false
	deploy_stage.visible = false
	achievements_stage.visible = false
	credits_stage.visible = false
	settings_stage.visible = true
	settings_stage.reload_from_disk()
	settings_stage.set_input_active(true)
	_refresh_hint_mode()


func _open_deploy_stage() -> void:
	_in_deploy = true
	_in_settings = false
	_in_achievements = false
	_in_credits = false
	_menu_index = 0
	_refresh_menu_buttons()
	settings_stage.set_input_active(false)
	settings_stage.visible = false
	logo_stage.visible = false
	achievements_stage.visible = false
	credits_stage.visible = false
	deploy_stage.visible = true
	delete_popup.visible = false
	_delete_open = false
	_deploy_cursor = 0
	_deploy_on_delete = false
	_rebuild_deploy_slots()
	_refresh_hint_mode()


func _open_achievements_stage() -> void:
	_in_achievements = true
	_in_settings = false
	_in_deploy = false
	_in_credits = false
	_menu_index = 1
	_refresh_menu_buttons()
	settings_stage.set_input_active(false)
	settings_stage.visible = false
	logo_stage.visible = false
	deploy_stage.visible = false
	credits_stage.visible = false
	achievements_stage.visible = true
	_switch_ach_tab(_ach_tab)
	_refresh_hint_mode()


func _open_credits_stage() -> void:
	_in_credits = true
	_in_settings = false
	_in_deploy = false
	_in_achievements = false
	_menu_index = 3
	_refresh_menu_buttons()
	settings_stage.set_input_active(false)
	settings_stage.visible = false
	logo_stage.visible = false
	deploy_stage.visible = false
	achievements_stage.visible = false
	_load_credits_text()
	credits_stage.visible = true
	_refresh_hint_mode()


func _load_credits_text() -> void:
	var fallback := "ANGGOTA KELOMPOK:\n- Ezra\n- Ibren\n- Greliyani"
	if FileAccess.file_exists(CREDITS_PATH):
		var f := FileAccess.open(CREDITS_PATH, FileAccess.READ)
		if f != null:
			var txt := f.get_as_text().strip_edges()
			credits_body.text = txt if not txt.is_empty() else fallback
			return
	credits_body.text = fallback


func _switch_ach_tab(tab_idx: int) -> void:
	_ach_tab = tab_idx
	ach_tab_ending_btn.set_pressed_no_signal(tab_idx == 0)
	ach_tab_capaian_btn.set_pressed_no_signal(tab_idx == 1)
	ach_tab_ending_btn.text = ("> Ending" if tab_idx == 0 else "Ending")
	ach_tab_capaian_btn.text = ("> Capaian" if tab_idx == 1 else "Capaian")
	_rebuild_achievements_list()


func _rebuild_achievements_list() -> void:
	for c in ach_list.get_children():
		c.queue_free()
	var end_cnt: int = AchievementManager.count_unlocked_endings()
	var end_tot: int = AchievementManager.ENDINGS_DEF.size()
	var cap_cnt: int = AchievementManager.count_unlocked_capaian()
	var cap_tot: int = AchievementManager.CAPAIAN_DEF.size()
	ach_summary_label.text = "Ending %d/%d · Capaian %d/%d" % [end_cnt, end_tot, cap_cnt, cap_tot]

	var defs: Array = AchievementManager.ENDINGS_DEF if _ach_tab == 0 else AchievementManager.CAPAIAN_DEF
	for d_var in defs:
		if not (d_var is Dictionary):
			continue
		var d := d_var as Dictionary
		var item_id := str(d.get("id", ""))
		var unlocked := AchievementManager.is_ending_unlocked(item_id) if _ach_tab == 0 else AchievementManager.is_capaian_unlocked(item_id)

		var card := PanelContainer.new()
		card.theme_type_variation = &"WidgetPanel"
		var margin := MarginContainer.new()
		margin.add_theme_constant_override("margin_left", 12)
		margin.add_theme_constant_override("margin_top", 8)
		margin.add_theme_constant_override("margin_right", 12)
		margin.add_theme_constant_override("margin_bottom", 8)
		card.add_child(margin)

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 3)
		margin.add_child(vb)

		var title_lbl := Label.new()
		if _ach_tab == 0:
			var num: int = int(d.get("number", 0))
			var kind: String = str(d.get("kind", "Ending"))
			if unlocked:
				title_lbl.text = "[TERBUKA] Ending #%d (%s) — %s" % [num, kind, str(d.get("title", item_id))]
			else:
				title_lbl.text = "[TERKUNCI] Ending #%d (%s) — ???" % [num, kind]
		else:
			title_lbl.text = "%s %s" % ["[TERBUKA]" if unlocked else "[TERKUNCI]", str(d.get("title", item_id))]
		title_lbl.add_theme_color_override("font_color", Color("#8ef0c0") if unlocked else Color(0.55, 0.55, 0.55, 1.0))
		title_lbl.add_theme_font_size_override("font_size", 14)
		vb.add_child(title_lbl)

		var desc_lbl := Label.new()
		if _ach_tab == 0 and not unlocked:
			desc_lbl.text = str(d.get("locked_hint", "Selesaikan jalur cerita terkait untuk membuka ending ini."))
		else:
			desc_lbl.text = str(d.get("desc", ""))
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.theme_type_variation = &"Dim" if unlocked else &"MicroFaint"
		vb.add_child(desc_lbl)
		ach_list.add_child(card)


func _open_quit_popup() -> void:
	_quit_open = true
	_quit_choice = 1
	quit_popup.visible = true
	_refresh_quit_buttons()


func _refresh_quit_buttons() -> void:
	quit_yes_btn.text = "> Yes" if _quit_choice == 0 else "  Yes"
	quit_no_btn.text = "> No" if _quit_choice == 1 else "  No"
	quit_yes_btn.set_pressed_no_signal(_quit_choice == 0)
	quit_no_btn.set_pressed_no_signal(_quit_choice == 1)


func _resolve_quit(accepted: bool) -> void:
	SoundFx.play(&"click")
	_quit_open = false
	quit_popup.visible = false
	if accepted:
		get_tree().quit()


func _show_logo_stage() -> void:
	_in_settings = false
	_in_deploy = false
	_in_achievements = false
	_in_credits = false
	_delete_open = false
	delete_popup.visible = false
	settings_stage.set_input_active(false)
	settings_stage.visible = false
	deploy_stage.visible = false
	achievements_stage.visible = false
	credits_stage.visible = false
	logo_stage.visible = true
	_refresh_hint_mode()


func _refresh_hint_mode() -> void:
	var gp := AppSettings.using_gamepad
	gamepad_hint_panel.visible = gp
	nav_hint.visible = not gp
	if gp and gamepad_hint_panel != null:
		if gamepad_hint_label != null:
			gamepad_hint_label.text = AppSettings.build_menu_gamepad_hint(_settings)
		gamepad_hint_panel.reset_size()
		var sz := gamepad_hint_panel.get_combined_minimum_size().max(gamepad_hint_panel.size)
		gamepad_hint_panel.offset_right = -36.0
		gamepad_hint_panel.offset_bottom = -36.0
		gamepad_hint_panel.offset_left = -36.0 - sz.x
		gamepad_hint_panel.offset_top = -36.0 - sz.y
	if not gp:
		if _in_settings:
			nav_hint.text = "↑↓ opsi  ·  tab kategori  ·  enter / → ubah  ·  ← / backspace kembali"
		elif _in_deploy:
			nav_hint.text = "↑↓ pilih slot  ·  enter / → mulai  ·  tab hapus  ·  ← kembali"
		elif _in_achievements:
			nav_hint.text = "tab ganti Ending/Capaian  ·  ← / backspace kembali"
		elif _in_credits:
			nav_hint.text = "← / backspace / esc kembali"
		else:
			nav_hint.text = "↑↓ pilih  ·  enter / → buka  ·  klik"


func _load_logo_texture() -> Texture2D:
	if ResourceLoader.exists(LOGO_PATH):
		var res := ResourceLoader.load(LOGO_PATH)
		if res is Texture2D:
			return res
	var img := Image.load_from_file(ProjectSettings.globalize_path(LOGO_PATH))
	if img != null and not img.is_empty():
		return ImageTexture.create_from_image(img)
	return null


func _on_settings_applied(_data: Dictionary) -> void:
	_settings = AppSettings.apply_to_scene(crt_overlay)
	_refresh_hint_mode()


# ---------------------------------------------------------------- daftar save di deploy

func _rebuild_deploy_slots() -> void:
	for c in deploy_slots_list.get_children():
		c.queue_free()
	_save_entries.clear()
	_slot_load_btns.clear()
	_slot_del_btns.clear()

	var auto := SaveManager.get_autosave()
	if not auto.is_empty():
		_save_entries.append(auto)

	var slots := SaveManager.get_sorted_slots()
	for s in slots:
		_save_entries.append(s)

	if _save_entries.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "Belum ada autosave atau save slot tersimpan."
		empty_lbl.theme_type_variation = &"MicroFaint"
		deploy_slots_list.add_child(empty_lbl)
	else:
		for i in _save_entries.size():
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 6)

			var load_btn := Button.new()
			load_btn.custom_minimum_size = Vector2(0.0, 38.0)
			load_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			load_btn.focus_mode = Control.FOCUS_NONE
			load_btn.toggle_mode = true
			load_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			load_btn.theme_type_variation = &"DockButton"
			load_btn.pressed.connect(_launch_saved_entry.bind(i))
			row.add_child(load_btn)
			_slot_load_btns.append(load_btn)

			var del_btn := Button.new()
			del_btn.custom_minimum_size = Vector2(78.0, 38.0)
			del_btn.focus_mode = Control.FOCUS_NONE
			del_btn.toggle_mode = true
			del_btn.theme_type_variation = &"DockButton"
			del_btn.text = "Hapus"
			del_btn.pressed.connect(_request_delete_entry.bind(i))
			row.add_child(del_btn)
			_slot_del_btns.append(del_btn)

			deploy_slots_list.add_child(row)

	_refresh_deploy_cursor()


func _refresh_deploy_cursor() -> void:
	var on_new := (_deploy_cursor == 0)
	new_game_button.text = (" > " if on_new else "   ") + "Game Baru  ·  Shift Hari 1 (18:00 - 21:00)"
	new_game_button.set_pressed_no_signal(on_new)

	for i in _save_entries.size():
		var entry := _save_entries[i]
		var label := str(entry.get("label", "Slot"))
		var day := int(entry.get("current_day", 1))
		var clock := str(entry.get("shift_clock", "18:00"))
		var ts := str(entry.get("timestamp", ""))
		var row_sel := (_deploy_cursor == i + 1)
		var load_sel := row_sel and not _deploy_on_delete
		var del_sel := row_sel and _deploy_on_delete

		_slot_load_btns[i].text = (" > " if load_sel else "   ") + "%s  ·  Hari %d (%s)  ·  %s" % [label, day, clock, ts]
		_slot_load_btns[i].set_pressed_no_signal(load_sel)
		_slot_del_btns[i].text = "> Hapus" if del_sel else "Hapus"
		_slot_del_btns[i].set_pressed_no_signal(del_sel)


func _request_delete_entry(entry_index: int) -> void:
	if entry_index < 0 or entry_index >= _save_entries.size():
		return
	var entry := _save_entries[entry_index]
	_pending_delete_id = str(entry.get("id", ""))
	_delete_open = true
	_delete_choice = 0
	delete_target_label.text = "%s (%s) akan dihapus permanen." % [
		str(entry.get("label", "Save")),
		str(entry.get("timestamp", ""))
	]
	delete_popup.visible = true
	_refresh_delete_buttons()


func _refresh_delete_buttons() -> void:
	delete_yes_btn.text = "> Ya (Hapus)" if _delete_choice == 0 else "  Ya (Hapus)"
	delete_no_btn.text = "> Tidak" if _delete_choice == 1 else "  Tidak"
	delete_yes_btn.set_pressed_no_signal(_delete_choice == 0)
	delete_no_btn.set_pressed_no_signal(_delete_choice == 1)


func _resolve_delete(accepted: bool) -> void:
	SoundFx.play(&"click")
	_delete_open = false
	delete_popup.visible = false
	if accepted and not _pending_delete_id.is_empty():
		SaveManager.delete_slot(_pending_delete_id)
		_pending_delete_id = ""
		_deploy_cursor = 0
		_deploy_on_delete = false
		_rebuild_deploy_slots()
	else:
		_pending_delete_id = ""


func _launch_new_game() -> void:
	SaveManager.pending_load_data = {}
	_start_deploy(DEPLOY_MESSAGE_NEW, PROLOGUE_SCENE_PATH)


func _launch_saved_entry(entry_index: int) -> void:
	if entry_index < 0 or entry_index >= _save_entries.size():
		return
	var entry := _save_entries[entry_index]
	SaveManager.pending_load_data = entry.duplicate(true)
	var day := int(entry.get("current_day", 1))
	var clock := str(entry.get("shift_clock", "18:00"))
	_start_deploy("Memuat Shift Hari %d, %s" % [day, clock], DESKTOP_SCENE_PATH)


# ---------------------------------------------------------------- input

func _process(delta: float) -> void:
	if _is_deploying:
		return
	if _stick_nav_cooldown > 0.0:
		_stick_nav_cooldown = maxf(0.0, _stick_nav_cooldown - delta)
	elif AppSettings.using_gamepad:
		var ly := Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)
		var lx := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
		if absf(ly) > 0.55:
			_emit_key(KEY_DOWN if ly > 0.0 else KEY_UP)
			_stick_nav_cooldown = 0.2
		elif absf(lx) > 0.65:
			_emit_key(KEY_RIGHT if lx > 0.0 else KEY_LEFT)
			_stick_nav_cooldown = 0.22


func _input(event: InputEvent) -> void:
	if _is_deploying:
		return

	var dev_change := AppSettings.detect_input_device(event)
	if dev_change != 0:
		_refresh_hint_mode()

	if event is InputEventJoypadButton:
		var jb := event as InputEventJoypadButton
		if jb.pressed:
			if _in_settings and settings_stage.is_capturing_gamepad():
				settings_stage.capture_joypad_button(jb.button_index)
				get_viewport().set_input_as_handled()
				return
			match jb.button_index:
				JOY_BUTTON_DPAD_UP:
					_emit_key(KEY_UP)
				JOY_BUTTON_DPAD_DOWN:
					_emit_key(KEY_DOWN)
				JOY_BUTTON_DPAD_LEFT:
					_emit_key(KEY_LEFT)
				JOY_BUTTON_DPAD_RIGHT:
					_emit_key(KEY_RIGHT)
				_:
					var gp_action: String = AppSettings.gp_action_for(_settings, jb.button_index)
					match gp_action:
						"gp_tab":
							_emit_key(KEY_TAB)
						"gp_confirm", "gp_resize":
							_emit_key(KEY_ENTER)
						"gp_cancel":
							_emit_key(KEY_BACKSPACE)
			get_viewport().set_input_as_handled()
		return

	if event is InputEventJoypadMotion:
		var jm := event as InputEventJoypadMotion
		if jm.axis == JOY_AXIS_TRIGGER_LEFT and jm.axis_value > 0.55 and _stick_nav_cooldown <= 0.0:
			_emit_key(KEY_UP)
			_stick_nav_cooldown = 0.22
		elif jm.axis == JOY_AXIS_TRIGGER_RIGHT and jm.axis_value > 0.55 and _stick_nav_cooldown <= 0.0:
			_emit_key(KEY_DOWN)
			_stick_nav_cooldown = 0.22
		return

	if _in_settings:
		return

	if not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return

	if _quit_open:
		match key.keycode:
			KEY_TAB, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN:
				SoundFx.play(&"nav")
				_quit_choice = 1 - _quit_choice
				_refresh_quit_buttons()
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_resolve_quit(_quit_choice == 0)
			KEY_ESCAPE, KEY_BACKSPACE:
				_resolve_quit(false)
			_:
				return
		get_viewport().set_input_as_handled()
		return

	if _in_achievements:
		if key.keycode == KEY_TAB or key.keycode == KEY_LEFT or key.keycode == KEY_RIGHT:
			if key.keycode == KEY_LEFT and _ach_tab == 0:
				_show_logo_stage()
			else:
				_switch_ach_tab(1 - _ach_tab)
			get_viewport().set_input_as_handled()
		elif key.keycode in [KEY_ESCAPE, KEY_BACKSPACE]:
			_show_logo_stage()
			get_viewport().set_input_as_handled()
		return

	if _in_credits:
		if key.keycode in [KEY_ESCAPE, KEY_BACKSPACE, KEY_LEFT]:
			_show_logo_stage()
			get_viewport().set_input_as_handled()
		return

	if _in_deploy:
		_handle_deploy_key(key)
		return

	match key.keycode:
		KEY_ENTER, KEY_KP_ENTER:
			SoundFx.play(&"click")
			_activate_menu_index(_menu_index)
			get_viewport().set_input_as_handled()
			return
	var scheme := str(_settings.get("nav_scheme", "arrows"))
	var dir := AppSettings.nav_dir(key.keycode, scheme)
	if dir.y < 0:
		SoundFx.play(&"nav")
		_menu_index = (_menu_index - 1 + _menu_buttons.size()) % _menu_buttons.size()
		_refresh_menu_buttons()
	elif dir.y > 0:
		SoundFx.play(&"nav")
		_menu_index = (_menu_index + 1) % _menu_buttons.size()
		_refresh_menu_buttons()
	elif dir.x > 0:
		SoundFx.play(&"click")
		_activate_menu_index(_menu_index)
	else:
		return
	get_viewport().set_input_as_handled()


func _handle_deploy_key(key: InputEventKey) -> void:
	if _delete_open:
		match key.keycode:
			KEY_TAB, KEY_LEFT, KEY_RIGHT:
				SoundFx.play(&"nav")
				_delete_choice = 1 - _delete_choice
				_refresh_delete_buttons()
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_resolve_delete(_delete_choice == 0)
			KEY_ESCAPE, KEY_BACKSPACE:
				_resolve_delete(false)
			_:
				return
		get_viewport().set_input_as_handled()
		return

	var total := 1 + _save_entries.size()
	var scheme := str(_settings.get("nav_scheme", "arrows"))
	var dir := AppSettings.nav_dir(key.keycode, scheme)

	if dir.y < 0:
		SoundFx.play(&"nav")
		_deploy_cursor = (_deploy_cursor - 1 + total) % total
		_deploy_on_delete = false
		_refresh_deploy_cursor()
	elif dir.y > 0:
		SoundFx.play(&"nav")
		_deploy_cursor = (_deploy_cursor + 1) % total
		_deploy_on_delete = false
		_refresh_deploy_cursor()
	elif key.keycode == KEY_TAB and _deploy_cursor > 0:
		SoundFx.play(&"nav")
		_deploy_on_delete = not _deploy_on_delete
		_refresh_deploy_cursor()
	elif key.keycode in [KEY_ENTER, KEY_KP_ENTER] or dir.x > 0:
		SoundFx.play(&"click")
		if _deploy_cursor == 0:
			_launch_new_game()
		elif _deploy_on_delete:
			_request_delete_entry(_deploy_cursor - 1)
		else:
			_launch_saved_entry(_deploy_cursor - 1)
	elif key.keycode in [KEY_BACKSPACE, KEY_ESCAPE] or dir.x < 0:
		SoundFx.play(&"click")
		_show_logo_stage()
	else:
		return
	get_viewport().set_input_as_handled()


func _emit_key(code: Key) -> void:
	for p in [true, false]:
		var kev := InputEventKey.new()
		kev.keycode = code
		kev.pressed = p
		AppSettings.parse_synthetic_event(kev)


func _start_deploy(message: String, target_scene: String = DESKTOP_SCENE_PATH) -> void:
	if _is_deploying:
		return
	_is_deploying = true
	settings_stage.set_input_active(false)
	var fast := bool(_settings.get("intro_fast", false))
	var fade_dur := 0.22 if fast else 0.45
	var char_delay := 0.032 if fast else 0.06
	var hold_dur := 0.55 if fast else 1.15

	deploy_overlay.visible = true
	deploy_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	deploy_overlay.color = Color(0.0313726, 0.0313726, 0.0313726, 0.0)
	deploy_text.text = ""
	deploy_text.modulate.a = 1.0

	var fade := create_tween()
	fade.tween_property(deploy_overlay, "color:a", 1.0, fade_dur)
	await fade.finished

	await get_tree().create_timer(0.15 if fast else 0.3).timeout

	for i in range(1, message.length() + 1):
		if not is_inside_tree():
			return
		deploy_text.text = message.substr(0, i) + "_"
		SoundFx.play(&"type")
		await get_tree().create_timer(char_delay).timeout

	deploy_text.text = message
	await get_tree().create_timer(hold_dur).timeout

	var text_fade := create_tween()
	text_fade.tween_property(deploy_text, "modulate:a", 0.0, 0.3)
	await text_fade.finished

	get_tree().change_scene_to_file(target_scene)
