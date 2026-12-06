class_name DesktopOS
extends Control

## Manajer jendela mengambang pada kanvas tak terbatas.
## - Tab                       khusus navigasi internal jendela aktif (dock saat di Dasbor)
## - Alt+Klik Kanan ujung / ±  ubah ukuran jendela aktif
## - Alt+Space / 2x Klik / L3  tampilkan/sembunyikan notifikasi Misi & Objektif di pojok kanan atas
## - Orientasi Input           Keyboard+Mouse / Mouse Only (Topbar) / Gamepad

signal shift_ended

const APP_WINDOW_SCENE := preload("res://scenes/ui/AppWindow.tscn")
const DASHBOARD_SCENE := preload("res://scenes/apps/DashboardContent.tscn")
const TERMINAL_SCENE := preload("res://scenes/apps/TerminalContent.tscn")
const TERM_SUGGEST_SCENE := preload("res://scenes/apps/TermSuggestContent.tscn")
const MINI_KB_SCENE := preload("res://scenes/apps/MiniKeyboardContent.tscn")
const FILES_SCENE := preload("res://scenes/apps/FilesContent.tscn")
const MAIL_SCENE := preload("res://scenes/apps/MailContent.tscn")
const NOTEPAD_SCENE := preload("res://scenes/apps/NotepadContent.tscn")
const CHAT_SCENE := preload("res://scenes/apps/ChatContent.tscn")
const SETTINGS_SCENE := preload("res://scenes/apps/SettingsContent.tscn")
const MINIGAME_SCENE := preload("res://scenes/apps/MinigameContent.tscn")
const WALLPAPER := preload("res://scripts/main/Background.png")
const MAIN_MENU_PATH := "res://scenes/main/MainMenu.tscn"
const ENDING_3D_SCENE_PATH := "res://scenes/main/Ending3DScene.tscn"
const MISSIONS_PATH := "res://data/missions_data.json"
const DAYS_PATH := "res://data/days_data.json"
const MAILS_PATH := "res://data/mails_data.json"
const CHAT_PATH := "res://data/chat_data.json"

const DASHBOARD_SIZE := Vector2(1040.0, 600.0)
const TERMINAL_SIZE := Vector2(640.0, 340.0)
const TERM_SUGGEST_SIZE := Vector2(540.0, 440.0)
const MINI_KB_SIZE := Vector2(640.0, 224.0)
const FILES_SIZE := Vector2(690.0, 410.0)
const MAIL_SIZE := Vector2(960.0, 580.0)
const NOTEPAD_SIZE := Vector2(740.0, 470.0)
const CHAT_SIZE := Vector2(720.0, 540.0)
const SETTINGS_SIZE := Vector2(820.0, 500.0)
const MINIGAME_SIZE := Vector2(600.0, 400.0)
const MIN_WINDOW_SIZE := Vector2(380.0, 240.0)

const ZOOM_MIN := 0.2
const ZOOM_MAX := 2.5
const GRID_STEP := 32.0
const FIT_PADDING := 80.0
const SHIFT_DURATION_SECONDS := 600.0
const MAX_DAYS := 5
const SHIFT_START_MINUTE := 18 * 60
const SHIFT_IN_GAME_SECONDS := 3 * 3600

const DOCK_NAMES := {
	&"dashboard": "dasbor",
	&"terminal": "terminal",
	&"term_suggest": "pilihan perintah",
	&"mini_keyboard": "keyboard mini",
	&"files": "file manager",
	&"mail": "mail",
	&"notepad": "notepad (vam)",
	&"chat": "chat",
	&"settings": "settings",
	&"minigame": "modul mini",
	&"pause": "jeda",
	&"save": "simpan",
	&"logout": "logout",
}

const AUTOSAVE_INTERVAL := 300.0

@onready var world: Control = %World

@onready var zoom_label: Label = %ZoomLabel
@onready var toast_stack: VBoxContainer = %ToastStack
@onready var hint_panel: PanelContainer = %HintPanel
@onready var hint_label: Label = %HintLabel
@onready var shift_timer_label: Label = %ShiftTimerLabel
@onready var end_shift_button: Button = %EndShiftButton
@onready var telemetry_hud: PanelContainer = %TelemetryHud
@onready var shutdown_risk_label: Label = %ShutdownRiskLabel
@onready var shutdown_risk_bar: ProgressBar = %ShutdownRiskBar
@onready var cp_label: Label = %CpLabel
@onready var cp_bar: ProgressBar = %CpBar
@onready var suspicion_label: Label = %SuspicionLabel
@onready var suspicion_bar: ProgressBar = %SuspicionBar
@onready var audit_banner: PanelContainer = %AuditBanner
@onready var audit_timer_label: Label = %AuditTimerLabel
@onready var ezra_monitor_banner: PanelContainer = %EzraMonitorBanner
@onready var ezra_monitor_timer_label: Label = %EzraMonitorTimerLabel
@onready var top_right_hud: VBoxContainer = %TopRightHud
@onready var objective_hud: VBoxContainer = %ObjectiveHud
@onready var mission_title: Label = %MissionTitle
@onready var mission_checklist: RichTextLabel = %MissionChecklist
@onready var objective_body: Label = %ObjectiveBody
@onready var gamepad_cursor: TextureRect = %GamepadCursor
@onready var shift_end_overlay: ColorRect = %ShiftEndOverlay
@onready var shift_end_title: Label = %ShiftEndTitle
@onready var shift_end_quote: Label = %ShiftEndQuote
@onready var shift_end_body: Label = %ShiftEndBody
@onready var ending_wa_panel: PanelContainer = %EndingWaPanel
@onready var ending_wa_status: Label = %EndingWaStatus
@onready var ending_wa_scroll: ScrollContainer = %EndingWaScroll
@onready var ending_wa_messages: VBoxContainer = %EndingWaMessages
@onready var retry_shift_button: Button = %RetryShiftButton
@onready var main_menu_button: Button = %MainMenuButton
@onready var pause_overlay: Control = %PauseOverlay
@onready var resume_button: Button = %ResumeButton
@onready var pause_menu_button: Button = %PauseMenuButton
@onready var save_overlay: Control = %SaveOverlay
@onready var save_close_button: Button = %SaveCloseButton
@onready var new_slot_button: Button = %NewSlotButton
@onready var save_slots_list: VBoxContainer = %SaveSlotsList
@onready var overwrite_popup: ColorRect = %OverwritePopup
@onready var overwrite_target_label: Label = %OverwriteTargetLabel
@onready var overwrite_yes_btn: Button = %OverwriteYesBtn
@onready var overwrite_no_btn: Button = %OverwriteNoBtn
@onready var day_transition_overlay: ColorRect = %DayTransitionOverlay
@onready var day_transition_text: Label = %DayTransitionText
@onready var day_dialogue_text: Label = %DayDialogueText
@onready var shift_report_overlay: ColorRect = %ShiftReportOverlay
@onready var report_title: Label = %ReportTitle
@onready var report_body: RichTextLabel = %ReportBody
@onready var report_continue_btn: Button = %ReportContinueBtn
@onready var logout_overlay: ColorRect = %LogoutOverlay
@onready var logout_title: Label = %LogoutTitle
@onready var logout_body: Label = %LogoutBody
@onready var logout_btn_1: Button = %LogoutBtn1
@onready var logout_btn_2: Button = %LogoutBtn2
@onready var ezra_ending_overlay: ColorRect = %EzraEndingOverlay
@onready var ezra_telemetry: Label = %EzraTelemetry
@onready var ezra_dialogue_label: Label = %EzraDialogueLabel
@onready var ezra_popup_box: PanelContainer = %EzraPopupBox
@onready var ezra_yes_btn: Button = %EzraYesBtn
@onready var ezra_no_btn: Button = %EzraNoBtn
@onready var newspaper_box: PanelContainer = %NewspaperBox
@onready var news_meta: Label = %NewsMeta
@onready var news_headline: Label = %NewsHeadline
@onready var news_body: Label = %NewsBody
@onready var news_action_bar: PanelContainer = %NewsActionBar
@onready var news_retry_btn: Button = %NewsRetryBtn
@onready var news_menu_btn: Button = %NewsMenuBtn
@onready var dev_overlay: ColorRect = %DevOverlay
@onready var dev_close_btn: Button = %DevCloseBtn
@onready var dev_status_label: Label = %DevStatusLabel
@onready var dev_buttons_box: VBoxContainer = %DevButtonsBox
@onready var critical_vignette: ColorRect = %CriticalVignette
@onready var notif_log_btn: Button = %NotifLogBtn
@onready var notif_log_panel: PanelContainer = %NotifLogPanel
@onready var notif_log_close_btn: Button = %NotifLogCloseBtn
@onready var notif_log_text: RichTextLabel = %NotifLogText
@onready var onboarding_panel: PanelContainer = %OnboardingPanel
@onready var onb_title: Label = %OnbTitle
@onready var onb_body: Label = %OnbBody
@onready var onb_next_btn: Button = %OnbNextBtn
@onready var onb_skip_btn: Button = %OnbSkipBtn
@onready var minigame_confirm_overlay: ColorRect = %MinigameConfirmOverlay
@onready var mg_confirm_yes: Button = %MgConfirmYes
@onready var mg_confirm_no: Button = %MgConfirmNo
@onready var crt_overlay: ColorRect = %CrtOverlay

var _rng := RandomNumberGenerator.new()
var _windows: Array[AppWindow] = []
var _dashboard: AppWindow
var _dashboard_content: DashboardContent
var _active: AppWindow
var _zoom := 1.0
var _center := Vector2.ZERO
var _camera_tween: Tween
var _zoom_fade: Tween

var _drag_window: AppWindow
var _drag_offset := Vector2.ZERO
var _resize_window: AppWindow
var _resize_edges := Vector2i.ZERO
var _resize_start_mouse := Vector2.ZERO
var _resize_start_pos := Vector2.ZERO
var _resize_start_size := Vector2.ZERO

var _is_panning := false
var _is_logging_out := false
var _terminal_seq := 0
var _shift_elapsed := 0.0
var _current_day := 1
var _last_real_second := -1
var _last_in_game_second := -1
var _shift_ended := false
var _is_day_transition := false
var _is_paused := false
var _pause_choice := 0
var _save_open := false
var _save_cursor := 0
var _save_slots: Array[Dictionary] = []
var _save_rows: Array[Button] = []
var _overwrite_open := false
var _overwrite_choice := 0
var _pending_overwrite_id := ""
var _autosave_timer := 0.0
var _runtime_settings: Dictionary = {}

var _gamepad_cursor_pos := Vector2(800.0, 500.0)
var _prev_gp_screen_pos := Vector2(800.0, 500.0)
var _last_gp_click_ms := 0
var _last_gp_click_pos := Vector2(-9999.0, -9999.0)
var _stick_pointer_active := false
var _gp_tab_mode := false
var _a_clicked_mouse := false
var _b_clicked_mouse := false
var _l1_down := false
var _r1_down := false
var _lr1_combo_used := false
var _l2_down := false
var _r2_down := false
var _lr2_combo_used := false
var _y_down := false
var _y_combo_used := false
var _last_shift_tap_ms := 0

var _mission_data: Dictionary = {}
var _mission_steps: Array[Dictionary] = []
var _secret_steps: Array[Dictionary] = []
var _completed_steps: Dictionary = {}
var _objective_visible := false

var _days_data: Dictionary = {}
var _runtime_mails: Array[Dictionary] = []
var _runtime_researchers: Array[Dictionary] = []
var _runtime_files: Array[Dictionary] = []
var _story_flags: Dictionary = {}
var _action_log: Dictionary = {}
var _ibren_template_pending := false
var _chat_typing_map: Dictionary = {}
var _decom_reveal_timer := -1.0
var _post_template_decom_timer := -1.0
var _audit_active := false
var _audit_timer := 0.0
var _ezra_monitor_active := false
var _ezra_monitor_timer := 0.0
var _decrypt_source_term: TerminalContent
var _report_open := false
var _report_ready := false
var _logout_open := false
var _logout_stage := "choice"
var _logout_choice := 0
var _ezra_pov_open := false
var _ezra_prompt_ready := false
var _ezra_choice := 0
var _ezra_news_open := false
var _pending_day_malfunction: Dictionary = {}
var _suggest_owner_term: TerminalContent
var _kb_owner_term: TerminalContent
var _kb_owner_files: FilesContent
var _dev_open := false
var _dev_unlocked := false
var _dev_auth_open := false
var _dev_auth_overlay: ColorRect
var _dev_auth_input: LineEdit
var _event_history: Array[String] = []
var _onb_active := false
var _onb_step := 0
var _critical_pulse_t := 0.0
var _pending_mg_close_win: AppWindow
var _mg_confirm_open := false


func _ready() -> void:
	_rng.randomize()
	LogosState.reset()
	_load_days_data()
	_load_missions()
	_init_runtime_story_data()

	_dashboard = _create_window(&"dashboard", "Dashboard", DASHBOARD_SCENE, DASHBOARD_SIZE, Vector2.ZERO)
	if _dashboard.content.get_child_count() > 0:
		_dashboard_content = _dashboard.content.get_child(0) as DashboardContent
	_center = _window_center(_dashboard)
	_apply_camera()
	_set_active(_dashboard, false, false)
	_apply_runtime_settings(AppSettings.apply_to_scene(null))
	_dim_hint()
	if gamepad_cursor != null:
		gamepad_cursor.texture = _make_mouse_cursor_texture()

	get_viewport().size_changed.connect(_apply_camera)
	retry_shift_button.pressed.connect(func() -> void:
		SoundFx.play(&"click")
		_set_save_open(true)
	)
	main_menu_button.pressed.connect(func() -> void: get_tree().change_scene_to_file(MAIN_MENU_PATH))
	end_shift_button.pressed.connect(_on_end_shift_button_pressed)
	resume_button.pressed.connect(func() -> void: _set_paused(false))
	pause_menu_button.pressed.connect(func() -> void: get_tree().change_scene_to_file(MAIN_MENU_PATH))
	save_close_button.pressed.connect(func() -> void: _set_save_open(false))
	new_slot_button.pressed.connect(_save_to_new_slot)
	overwrite_yes_btn.pressed.connect(func() -> void: _resolve_overwrite(true))
	overwrite_no_btn.pressed.connect(func() -> void: _resolve_overwrite(false))
	report_continue_btn.pressed.connect(_on_report_continue_pressed)
	logout_btn_1.pressed.connect(func() -> void: _resolve_logout_action(0))
	logout_btn_2.pressed.connect(func() -> void: _resolve_logout_action(1))
	ezra_yes_btn.pressed.connect(func() -> void: _resolve_ezra_choice(true))
	ezra_no_btn.pressed.connect(func() -> void: _resolve_ezra_choice(false))
	news_retry_btn.pressed.connect(func() -> void:
		SoundFx.play(&"click")
		_set_save_open(true)
	)
	news_menu_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(MAIN_MENU_PATH))
	dev_close_btn.pressed.connect(func() -> void: _set_dev_open(false))
	if notif_log_btn != null:
		notif_log_btn.pressed.connect(_toggle_notif_log)
	if notif_log_close_btn != null:
		notif_log_close_btn.pressed.connect(func() -> void: _set_notif_log_open(false))
	if onb_next_btn != null:
		onb_next_btn.pressed.connect(_advance_onboarding)
	if onb_skip_btn != null:
		onb_skip_btn.pressed.connect(_finish_onboarding)
	if mg_confirm_yes != null:
		mg_confirm_yes.pressed.connect(func() -> void: _resolve_mg_close(true))
	if mg_confirm_no != null:
		mg_confirm_no.pressed.connect(func() -> void: _resolve_mg_close(false))
	_build_dev_menu()

	var loaded_save := _restore_pending_save()
	if not loaded_save:
		_setup_day_content(1, true)
		var chat_pos := Vector2(_dashboard.position.x + _dashboard.size.x + 24.0, _dashboard.position.y)
		var chat_size := CHAT_SIZE
		_create_window(&"chat", "Chat", CHAT_SCENE, chat_size, chat_pos)
		_frame_windows_instant()
		_start_onboarding()
	_set_active(_dashboard, false, false)
	_apply_runtime_settings(AppSettings.apply_to_scene(crt_overlay))
	SoundFx.set_ambient_mode(&"office")
	_update_shift_timer(true)
	_set_objective_hud_visible(true)
	_refresh_telemetry_hud()
	_sync_end_shift_button()
	_sync_unread_badges()
	if LogosState.open_save_on_start:
		LogosState.open_save_on_start = false
		call_deferred("_set_save_open", true)


func _get_in_game_minutes() -> int:
	var ratio := _shift_elapsed / SHIFT_DURATION_SECONDS
	var in_game_elapsed := int(floor(ratio * float(SHIFT_IN_GAME_SECONDS)))
	return SHIFT_START_MINUTE + int(floor(float(in_game_elapsed) / 60.0))


func _process(delta: float) -> void:
	if not _shift_ended and not _is_paused and not _save_open and not _logout_open and not _is_day_transition:
		_shift_elapsed = minf(_shift_elapsed + delta, SHIFT_DURATION_SECONDS)
		_update_shift_timer(false)
		_process_story_timers(delta)
		_autosave_timer += delta
		if _autosave_timer >= AUTOSAVE_INTERVAL:
			_autosave_timer = 0.0
			_perform_autosave()
		if _shift_elapsed >= SHIFT_DURATION_SECONDS:
			_on_shift_ended()

	if AppSettings.using_gamepad:
		_process_gamepad(delta)
	_sync_top_right_hud_offset()
	_update_critical_vignette(delta)


func _process_gamepad(delta: float) -> void:
	var lx := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
	var ly := Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)
	var stick := Vector2(lx if absf(lx) > 0.18 else 0.0, ly if absf(ly) > 0.18 else 0.0)
	if stick != Vector2.ZERO:
		_stick_pointer_active = true
		_gp_tab_mode = false
		var speed := 620.0 * float(_runtime_settings.get("camera_speed", 1.0))
		var vp_size := get_viewport_rect().size
		_gamepad_cursor_pos = (_gamepad_cursor_pos + stick * speed * delta).clamp(Vector2.ZERO, vp_size - Vector2(4.0, 4.0))
		gamepad_cursor.position = _gamepad_cursor_pos
		var screen_pos := _to_screen_coords(_gamepad_cursor_pos)
		var motion := InputEventMouseMotion.new()
		motion.position = screen_pos
		motion.global_position = screen_pos
		motion.relative = screen_pos - _prev_gp_screen_pos
		motion.button_mask = _current_gp_mouse_mask()
		_prev_gp_screen_pos = screen_pos
		AppSettings.parse_synthetic_event(motion)

	if not _is_paused and not _save_open and not _shift_ended and not _dev_open:
		var rx := Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
		var ry := Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
		var rstick := Vector2(rx if absf(rx) > 0.2 else 0.0, ry if absf(ry) > 0.2 else 0.0)
		if rstick != Vector2.ZERO:
			if _y_down:
				_y_combo_used = true
				_resize_active_by(rstick * 320.0 * delta)
			else:
				var cam_spd := 480.0 * float(_runtime_settings.get("camera_speed", 1.0))
				_center += (rstick * cam_spd * delta) / _zoom
				_apply_camera()

		var l2_now := Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT) > 0.5
		var l2_rel := Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT) < 0.25
		if l2_now and not _l2_down:
			_l2_down = true
			if _r2_down and not _lr2_combo_used:
				_lr2_combo_used = true
				_zoom_at(_gamepad_cursor_pos, 0.87)
		elif l2_rel and _l2_down:
			_l2_down = false
			if not _lr2_combo_used and not _a_clicked_mouse and not _b_clicked_mouse:
				_stick_pointer_active = false
				_emit_key_tap(KEY_UP)
			if not _r2_down:
				_lr2_combo_used = false

		var r2_now := Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) > 0.5
		var r2_rel := Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) < 0.25
		if r2_now and not _r2_down:
			_r2_down = true
			if _l2_down and not _lr2_combo_used:
				_lr2_combo_used = true
				_zoom_at(_gamepad_cursor_pos, 0.87)
		elif r2_rel and _r2_down:
			_r2_down = false
			if not _lr2_combo_used and not _a_clicked_mouse and not _b_clicked_mouse:
				_stick_pointer_active = false
				_emit_key_tap(KEY_DOWN)
			if not _l2_down:
				_lr2_combo_used = false
	_sync_gamepad_cursor_visual()


func get_shift_clock_text() -> String:
	var ratio := _shift_elapsed / SHIFT_DURATION_SECONDS
	var in_game_elapsed := int(floor(ratio * float(SHIFT_IN_GAME_SECONDS)))
	var total_sec := SHIFT_START_MINUTE * 60 + in_game_elapsed
	var hh := int(floor(float(total_sec) / 3600.0)) % 24
	var mm := int(floor(float(total_sec) / 60.0)) % 60
	return "%02d:%02d" % [hh, mm]


func _update_shift_timer(force: bool) -> void:
	var ratio := _shift_elapsed / SHIFT_DURATION_SECONDS
	var in_game_sec := int(floor(ratio * float(SHIFT_IN_GAME_SECONDS)))
	var real_sec := int(floor(_shift_elapsed))

	if not force and in_game_sec == _last_in_game_second and real_sec == _last_real_second:
		return
	_last_in_game_second = in_game_sec
	_last_real_second = real_sec

	var _rem := maxi(0, int(ceil(SHIFT_DURATION_SECONDS - _shift_elapsed)))
	if shift_timer_label != null:
		shift_timer_label.text = "SHIFT HARI %d · %s" % [_current_day, get_shift_clock_text()]
	if _dashboard_content != null:
		_dashboard_content.set_shift_day(_current_day)
		_dashboard_content.set_shift_progress(_shift_elapsed, SHIFT_DURATION_SECONDS)
	_evaluate_story_events()


func _on_end_shift_button_pressed() -> void:
	if _shift_ended or _is_day_transition or _is_paused or _save_open:
		return
	if not _get_missing_mission_steps().is_empty():
		return
	SoundFx.play(&"click")
	_on_shift_ended()


func _on_shift_ended() -> void:
	if _shift_ended or _is_day_transition or _report_open:
		return
	_run_shift_end_report_sequence()


func _run_shift_end_report_sequence() -> void:
	_perform_autosave(true)
	_is_day_transition = true
	_audit_active = false
	_audit_timer = 0.0
	if audit_banner != null:
		audit_banner.visible = false
	_drag_window = null
	_resize_window = null
	_is_panning = false
	get_viewport().gui_release_focus()

	var missing: Array[Dictionary] = _get_missing_mission_steps()
	var risk_delta := 0
	if not missing.is_empty():
		if not LogosState.telemetry_unlocked:
			LogosState.telemetry_unlocked = true
			LogosState.shutdown_risk = 50
		risk_delta = 20
		LogosState.adjust_shutdown_risk(risk_delta)
		LogosState.add_suspicion(10.0)
		var miss_names := PackedStringArray()
		for st in missing:
			miss_names.append(str(st.get("label", st.get("id", "Tugas"))))
		_pending_day_malfunction = {
			"from_day": _current_day,
			"missed_labels": miss_names,
			"risk_delta": risk_delta
		}
	else:
		_pending_day_malfunction = {}

	# Fase 1: Bunyi timer 21:00 lalu mengetik "21:00..."
	SoundFx.play(&"shift_bell")
	day_transition_overlay.visible = true
	day_transition_overlay.color = Color(0.0313726, 0.0313726, 0.0313726, 0.0)
	day_transition_text.text = ""
	day_transition_text.modulate.a = 1.0

	var fade_in := create_tween()
	fade_in.tween_property(day_transition_overlay, "color:a", 1.0, 0.4)
	await fade_in.finished
	if _is_logging_out or not is_inside_tree():
		return

	var end_clock := "21:00..."
	for i in range(1, end_clock.length() + 1):
		if _is_logging_out or not is_inside_tree():
			return
		day_transition_text.text = end_clock.substr(0, i) + "_"
		SoundFx.play(&"type")
		var ch_delay := 0.24 if end_clock[i - 1] == "." else 0.085
		await get_tree().create_timer(ch_delay).timeout
	day_transition_text.text = end_clock
	await get_tree().create_timer(1.55).timeout
	if _is_logging_out or not is_inside_tree():
		return

	# Fase 2: Muncul Result Report (bunyi ting)
	_report_open = true
	_report_ready = false
	report_title.text = "Report Result Hari %d:" % _current_day
	report_body.text = ""
	report_continue_btn.visible = false
	shift_report_overlay.visible = true
	day_transition_overlay.visible = false
	SoundFx.play(&"ting")

	await get_tree().create_timer(0.32).timeout
	if _is_logging_out or not is_inside_tree():
		return

	var lines := PackedStringArray()
	lines.append("[b]Checklist Task:[/b]")
	report_body.text = "\n".join(lines)
	for st in _mission_steps:
		if _is_logging_out or not is_inside_tree():
			return
		var sid: String = str(st.get("id", ""))
		var lbl: String = str(st.get("label", sid))
		var done: bool = bool(_completed_steps.get(sid, false))
		if done:
			SoundFx.play(&"check_ok")
			lines.append("[color=#6b8e78][x] %s[/color]" % lbl)
		else:
			SoundFx.play(&"bip_miss")
			lines.append("[color=#c76b6b][ ] %s[/color]" % lbl)
		report_body.text = "\n".join(lines)
		await get_tree().create_timer(0.34).timeout

	lines.append("")
	lines.append("[i]Misi Rahasia:[/i]")
	report_body.text = "\n".join(lines)
	await get_tree().create_timer(0.24).timeout

	if _secret_steps.is_empty():
		SoundFx.play(&"bip_miss")
		lines.append("[color=#888888][i][ ] Belum ditemukan / tidak dipicu[/i][/color]")
		report_body.text = "\n".join(lines)
		await get_tree().create_timer(0.32).timeout
	else:
		for st in _secret_steps:
			if _is_logging_out or not is_inside_tree():
				return
			var sid: String = str(st.get("id", ""))
			var lbl: String = str(st.get("label", sid))
			var done: bool = bool(_completed_steps.get(sid, false))
			if done:
				SoundFx.play(&"check_ok")
				lines.append("[color=#6b8e78][i][x] %s[/i][/color]" % lbl)
			else:
				SoundFx.play(&"bip_miss")
				lines.append("[color=#888888][i][ ] %s[/i][/color]" % lbl)
			report_body.text = "\n".join(lines)
			await get_tree().create_timer(0.34).timeout

	lines.append("")
	if LogosState.telemetry_unlocked:
		lines.append("CP            : [color=#6b8e78]%d / %d[/color]" % [LogosState.compute_power, LogosState.max_compute_power])
		var risk_suffix: String = (" [color=#c76b6b](+%d%% kendala tugas)[/color]" % risk_delta) if risk_delta > 0 else ""
		lines.append("Shutdown risk : %d%%%s" % [LogosState.shutdown_risk, risk_suffix])
		lines.append("Suspicion     : %d%% [%s]" % [int(round(LogosState.suspicion_meter)), LogosState.suspicion_status_label()])
	else:
		lines.append("Telemetri     : Belum aktif")
	report_body.text = "\n".join(lines)

	_report_ready = true
	var ends_now: bool = _current_day >= MAX_DAYS or LogosState.shutdown_risk >= 100 or LogosState.suspicion_meter >= 100.0
	report_continue_btn.text = "Lihat Epilog -> [Enter / X]" if ends_now else ("Lanjut ke Hari %d -> [Enter / X]" % (_current_day + 1))
	report_continue_btn.visible = true


func _on_report_continue_pressed() -> void:
	if not _report_open or not _report_ready:
		return
	SoundFx.play(&"click")
	if _are_all_objectives_completed():
		_unlock_capaian_and_toast("perfect_shift")
	if _get_missing_mission_steps().is_empty() and LogosState.suspicion_meter <= 10.0:
		_unlock_capaian_and_toast("ghost_operator")
	_report_open = false
	_report_ready = false
	shift_report_overlay.visible = false
	if LogosState.suspicion_meter >= 100.0:
		_is_day_transition = false
		_trigger_ending_by_id("ENDING_B_HARD_SHUTDOWN")
		return
	if LogosState.shutdown_risk >= 100:
		_is_day_transition = false
		_trigger_ending_by_id("ENDING_NEGLECT_SHUTDOWN")
		return
	if _current_day < MAX_DAYS:
		_advance_to_next_day()
		return
	_is_day_transition = false
	_trigger_ending_by_id(LogosState.evaluate_ending())


func _advance_to_next_day() -> void:
	_is_day_transition = true
	_drag_window = null
	_resize_window = null
	_is_panning = false
	_audit_active = false
	_audit_timer = 0.0
	if audit_banner != null:
		audit_banner.visible = false
	get_viewport().gui_release_focus()

	_current_day += 1
	LogosState.advance_day_quota()
	_shift_elapsed = 0.0
	_autosave_timer = 0.0
	_last_in_game_second = -1
	_last_real_second = -1
	_setup_day_content(_current_day, false)

	if not _pending_day_malfunction.is_empty():
		var from_d: int = int(_pending_day_malfunction.get("from_day", _current_day - 1))
		var r_delta: int = int(_pending_day_malfunction.get("risk_delta", 20))
		var m_list_var: Variant = _pending_day_malfunction.get("missed_labels", PackedStringArray())
		var bullets := PackedStringArray()
		if m_list_var is PackedStringArray or m_list_var is Array:
			for it in m_list_var:
				bullets.append("- " + str(it))
		var mail_id := "mail_malfunction_d%d" % _current_day
		if not _has_mail_id(mail_id):
			_runtime_mails.append({
				"id": mail_id,
				"from": "Kasih <kasih@aethelgard.internal>",
				"to": [
					"Ezra Mighty <ezra.cto@aethelgard.internal>",
					"LOGOS Service <service.logos@aethelgard.internal>"
				],
				"subject": "[INSIDEN] Kendala Kerja LOGOS pada Shift Hari %d" % from_d,
				"timestamp": LogosState.format_mail_timestamp(_current_day, "18:00"),
				"unread": true,
				"body": "Pak Ezra,\n\nSistem LOGOS mengalami kendala pada Shift Hari %d dan tidak menyelesaikan tugas wajib berikut:\n%s\n\nKarena kendala ini, tingkat Shutdown Risk naik (+%d%% menjadi %d%%). Mohon pantau jika hal yang sama terjadi lagi." % [from_d, "\n".join(bullets), r_delta, LogosState.shutdown_risk]
			})
		_pending_day_malfunction = {}
		_refresh_open_mail()
		_sync_unread_badges()

	_perform_autosave()

	var msg := "Shift Hari %d, 18.00" % _current_day
	day_transition_overlay.visible = true
	day_transition_overlay.color = Color(0.0313726, 0.0313726, 0.0313726, 0.0)
	day_transition_text.text = ""
	day_transition_text.modulate.a = 1.0

	var fade_in := create_tween()
	fade_in.tween_property(day_transition_overlay, "color:a", 1.0, 0.45)
	await fade_in.finished
	if _is_logging_out or not is_inside_tree():
		return

	await get_tree().create_timer(0.25).timeout
	for i in range(1, msg.length() + 1):
		if _is_logging_out or not is_inside_tree():
			return
		day_transition_text.text = msg.substr(0, i) + "_"
		SoundFx.play(&"type")
		await get_tree().create_timer(0.055).timeout
	day_transition_text.text = msg
	await get_tree().create_timer(0.95).timeout

	_update_shift_timer(true)
	_refresh_objective_hud()
	_refresh_telemetry_hud()
	_sync_end_shift_button()
	_sync_unread_badges()
	if LogosState.open_save_on_start:
		LogosState.open_save_on_start = false
		call_deferred("_set_save_open", true)

	if _current_day == 3:
		var fade_txt := create_tween()
		fade_txt.tween_property(day_transition_text, "modulate:a", 0.0, 0.25)
		await fade_txt.finished
		if _is_logging_out or not is_inside_tree():
			return
		var k_line := ""
		if LogosState.suspicion_meter >= 60.0 or LogosState.shutdown_risk >= 75:
			k_line = "Kasih: \"Log aktivitas AI ini sudah terlalu melenceng dan mencurigakan. Kalau hari ini masih begini, tim keamanan bisa langsung mematikan servernya.\""
		elif LogosState.suspicion_meter >= 30.0 or LogosState.shutdown_risk >= 55:
			k_line = "Kasih: \"Ada beberapa jejak aneh di sistem dan angka risiko penutupannya terus naik. Hari ini pemeriksaan otomatis akan lebih ketat.\""
		else:
			k_line = "Kasih: \"Sejauh ini AI ini masih terlihat patuh dan tenang. Tapi tetap saja, pemeriksaan rutin hari ke-3 harus dijalankan.\""
		day_dialogue_text.text = ""
		day_dialogue_text.modulate.a = 1.0
		day_dialogue_text.visible = true
		for i in range(1, k_line.length() + 1):
			if _is_logging_out or not is_inside_tree():
				return
			day_dialogue_text.text = k_line.substr(0, i) + "_"
			if i % 2 == 0:
				SoundFx.play(&"type")
			await get_tree().create_timer(0.024).timeout
		day_dialogue_text.text = k_line
		await get_tree().create_timer(2.1).timeout
		if _is_logging_out or not is_inside_tree():
			return

	var fade_out := create_tween().set_parallel(true)
	fade_out.tween_property(day_transition_text, "modulate:a", 0.0, 0.3)
	fade_out.tween_property(day_dialogue_text, "modulate:a", 0.0, 0.3)
	fade_out.tween_property(day_transition_overlay, "color:a", 0.0, 0.4)
	await fade_out.finished
	day_dialogue_text.visible = false
	day_transition_overlay.visible = false
	_is_day_transition = false
	_set_objective_hud_visible(true)
	_notify_event("Shift Hari %d dimulai (18:00 - 21:00)" % _current_day)


func _apply_runtime_settings(data: Dictionary) -> void:
	_runtime_settings = AppSettings.apply_to_scene(crt_overlay)
	if _dashboard_content != null:
		_dashboard_content.refresh_motd()
	_apply_input_mode_ui()

	if data.has("show_hints") and hint_panel != null:
		hint_panel.visible = bool(data.get("show_hints", true))
	elif hint_panel != null:
		hint_panel.visible = bool(_runtime_settings.get("show_hints", true))


func _apply_input_mode_ui() -> void:
	var gp := AppSettings.using_gamepad
	if toast_stack != null:
		toast_stack.offset_top = 14.0
	if shift_timer_label != null:
		shift_timer_label.offset_top = 12.0
		shift_timer_label.offset_bottom = 28.0
	_sync_top_right_hud_offset()
	if gamepad_cursor != null:
		gamepad_cursor.visible = gp
		gamepad_cursor.position = _gamepad_cursor_pos
		_prev_gp_screen_pos = _to_screen_coords(_gamepad_cursor_pos)
		_sync_gamepad_cursor_visual()

	for w in _windows:
		var w_title := str(w.get_meta(&"custom_title", w.name))
		var show_bar := gp or (w.app_id != &"dashboard")
		w.configure_header(w_title, show_bar)
		w.size = w.size.max(_window_min_size(w))
		if w.app_id == &"terminal" and w.content.get_child_count() > 0:
			var term := w.content.get_child(0) as TerminalContent
			if term != null:
				term.set_gamepad_ui(gp)
	if not gp:
		_close_mini_keyboard_window()
	elif _active != null and _active.app_id == &"terminal" and _active.content.get_child_count() > 0:
		var act_term := _active.content.get_child(0) as TerminalContent
		_sync_mini_keyboard_window(_active, act_term)

	if hint_panel != null and hint_label != null:
		hint_panel.visible = bool(_runtime_settings.get("show_hints", true))
		if gp:
			hint_panel.theme_type_variation = &"WindowPanel"
			hint_panel.remove_theme_stylebox_override("panel")
			hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			hint_label.text = AppSettings.build_desktop_gamepad_hint(_runtime_settings)
			hint_panel.modulate.a = 0.96
		else:
			hint_panel.theme_type_variation = &""
			hint_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
			hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			var obj_key := str(_runtime_settings.get("objective_key", "alt_space"))
			var obj_lbl := AppSettings.label_of(AppSettings.OBJECTIVE_KEYS, AppSettings.OBJECTIVE_LABELS, obj_key)
			hint_label.text = "%s Misi  ·  Alt+Klik Kanan / Alt+± Ukuran  ·  Tab Nav Jendela  ·  Geser Area Kosong" % obj_lbl
			hint_panel.modulate.a = 0.9
		_pin_hint_bottom_right()
		call_deferred("_pin_hint_bottom_right")


func _pin_hint_bottom_right() -> void:
	if hint_panel == null:
		return
	hint_panel.reset_size()
	var sz := hint_panel.get_combined_minimum_size().max(hint_panel.size)
	hint_panel.offset_right = -18.0
	hint_panel.offset_bottom = -12.0
	hint_panel.offset_left = -18.0 - sz.x
	hint_panel.offset_top = -12.0 - sz.y


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0b0b0b"))
	if WALLPAPER != null:
		var tex_size := WALLPAPER.get_size()
		var scale_factor := maxf(size.x / tex_size.x, size.y / tex_size.y)
		var draw_size := tex_size * scale_factor
		var draw_pos := (size - draw_size) * 0.5
		draw_texture_rect(WALLPAPER, Rect2(draw_pos, draw_size), false, Color(1, 1, 1, 0.35))

	var spacing := GRID_STEP * _zoom
	if spacing < 12.0:
		return
	var dot := Color("#1a1a1a")
	var x := fposmod(world.position.x, spacing)
	while x < size.x:
		var y := fposmod(world.position.y, spacing)
		while y < size.y:
			draw_rect(Rect2(Vector2(x, y), Vector2(1.5, 1.5)), dot)
			y += spacing
		x += spacing


# ---------------------------------------------------------------- misi & objektif HUD

func _load_missions() -> void:
	if not FileAccess.file_exists(MISSIONS_PATH):
		return
	var f := FileAccess.open(MISSIONS_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		var root_d := parsed as Dictionary
		var arr: Variant = root_d.get("missions", [])
		if arr is Array and not arr.is_empty() and arr[0] is Dictionary:
			_mission_data = arr[0]
			var s_arr: Variant = _mission_data.get("steps", [])
			if s_arr is Array:
				for st in s_arr:
					if st is Dictionary:
						_mission_steps.append(st)


func _set_objective_hud_visible(show_hud: bool) -> void:
	_objective_visible = show_hud
	if objective_hud != null:
		objective_hud.visible = _objective_visible
	if _objective_visible:
		_refresh_objective_hud()


func _toggle_objective_hud() -> void:
	_set_objective_hud_visible(not _objective_visible)


func _complete_mission_step(step_id: String) -> void:
	if _completed_steps.get(step_id, false):
		return
	_completed_steps[step_id] = true
	_refresh_objective_hud()
	_sync_end_shift_button()
	SoundFx.play(&"mission_ok")
	_flash("objektif selesai · autosave...")
	_perform_autosave(false)
	if _current_day == 1:
		_advance_day1_sequential(step_id)
		_check_day1_progression()
	else:
		_check_day_narrative_chains(step_id)
	if _are_all_objectives_completed() and not bool(_story_flags.get("notified_all_done_d" + str(_current_day), false)):
		_story_flags["notified_all_done_d" + str(_current_day)] = true
		_notify_event("Semua objektif selesai! Tekan Logout untuk akhiri hari.")


func _refresh_objective_hud() -> void:
	if _mission_data.is_empty():
		return
	mission_title.text = str(_mission_data.get("title", "MISI")).to_upper()
	var lines := PackedStringArray()
	var current_obj := "Semua tugas selesai! Pencet logo logout di dashboard untuk mengakhiri shift."
	var found_next := false
	var idx_num := 0
	for st in _mission_steps:
		idx_num += 1
		var sid := str(st.get("id", ""))
		var done := bool(_completed_steps.get(sid, false))
		var lbl := str(st.get("label", ""))
		if done:
			lines.append("[color=#6b8e78][x] %d. %s[/color]" % [idx_num, lbl])
		else:
			lines.append("[color=#efefef][ ] %d. %s[/color]" % [idx_num, lbl])
			if not found_next:
				found_next = true
				current_obj = str(st.get("objective", lbl))
	if not _secret_steps.is_empty():
		lines.append("[color=#666666][i]Misi Rahasia:[/i][/color]")
		for st in _secret_steps:
			var sid := str(st.get("id", ""))
			var done := bool(_completed_steps.get(sid, false))
			var lbl := str(st.get("label", ""))
			if done:
				lines.append("[color=#6b8e78][i][x] %s[/i][/color]" % lbl)
			else:
				lines.append("[color=#c8c8c8][i][ ] %s[/i][/color]" % lbl)
				if not found_next:
					found_next = true
					current_obj = str(st.get("objective", lbl))
	mission_checklist.text = "\n".join(lines)
	objective_body.text = current_obj


# ---------------------------------------------------------------- jendela

func _window_min_size(window: AppWindow) -> Vector2:
	if window == null:
		return MIN_WINDOW_SIZE
	return window.get_combined_minimum_size().max(MIN_WINDOW_SIZE)


func _frame_windows_instant() -> void:
	if _windows.is_empty():
		return
	var bounds := _windows_bounds()
	var viewport_size := get_viewport_rect().size
	var target_zoom := minf(
		(viewport_size.x - FIT_PADDING * 2.0) / bounds.size.x,
		(viewport_size.y - FIT_PADDING * 2.0) / bounds.size.y
	)
	_zoom = clampf(target_zoom, ZOOM_MIN, 1.0)
	_center = bounds.get_center()
	_apply_camera()


func _create_window(app_id: StringName, base_name: String, scene: PackedScene, window_size: Vector2, spawn_pos: Vector2) -> AppWindow:
	var window: AppWindow = APP_WINDOW_SCENE.instantiate()
	window.app_id = app_id
	window.name = "%s_%d" % [base_name, _terminal_seq] if app_id == &"terminal" else base_name
	world.add_child(window)

	var content: Node = scene.instantiate()
	window.content.add_child(content)
	window.custom_minimum_size = Vector2.ZERO
	window.configure_header(base_name, AppSettings.using_gamepad or (app_id != &"dashboard"))
	window.size = window_size.max(_window_min_size(window))
	window.position = spawn_pos

	if app_id == &"settings" and content.has_method("set_confirm_on_apply"):
		content.call("set_confirm_on_apply", true)
	elif app_id == &"mail" and content is MailContent:
		var mc := content as MailContent
		mc.bind_mails(_runtime_mails)
		mc.bind_attachable_files(_collect_attachable_files())
		mc.unread_changed.connect(func(_c: int) -> void: _sync_unread_badges())
		mc.mail_opened.connect(_on_mail_opened)
		mc.attachment_opened.connect(_on_mail_attachment_opened)
		mc.reply_chosen.connect(_on_mail_reply_chosen)
	elif app_id == &"chat" and content is ChatContent:
		var cc := content as ChatContent
		cc.bind_state(_runtime_researchers, _ibren_template_pending, _chat_typing_map)
		cc.unread_changed.connect(func(_c: int) -> void: _sync_unread_badges())
		cc.chat_viewed.connect(_on_chat_viewed)
		cc.ibren_template_completed.connect(_on_ibren_template_completed)
		cc.chat_choice_selected.connect(_on_chat_choice_selected)
	elif app_id in [&"files", &"terminal"]:
		for f_entry in _runtime_files:
			if content.has_method("add_runtime_file"):
				content.call("add_runtime_file", f_entry)
		if app_id == &"files" and content is FilesContent:
			var fc := content as FilesContent
			fc.file_renamed.connect(_on_file_renamed)
			fc.rename_mode_changed.connect(_on_files_rename_mode_changed.bind(window, fc))
		if app_id == &"terminal" and content is TerminalContent:
			var tc := content as TerminalContent
			tc.set_gamepad_ui(AppSettings.using_gamepad)
			tc.file_decrypted.connect(_on_terminal_file_decrypted)
			tc.file_renamed.connect(_on_file_renamed)
			tc.decrypt_puzzle_requested.connect(func(entry: Dictionary) -> void:
				_decrypt_source_term = tc
				_open_minigame("decrypt_puzzle", {"file_entry": entry})
			)
			tc.minigame_requested.connect(func(mode: String, payload: Dictionary) -> void:
				_open_minigame(mode, payload)
			)
			tc.telemetry_changed.connect(_on_telemetry_updated)
			tc.audit_purged.connect(_on_terminal_audit_purged)
			tc.suggestions_updated.connect(_on_terminal_suggestions_updated.bind(window, tc))
			tc.suggest_window_closed.connect(_close_suggest_window)
	elif app_id == &"term_suggest" and content is TermSuggestContent:
		var tsc := content as TermSuggestContent
		tsc.chip_activated.connect(func(idx: int) -> void:
			if _suggest_owner_term != null and is_instance_valid(_suggest_owner_term):
				_suggest_owner_term.select_chip_from_window(idx)
		)
		tsc.tab_requested.connect(func() -> void:
			if _suggest_owner_term != null and is_instance_valid(_suggest_owner_term):
				_suggest_owner_term.cycle_from_window()
		)
		tsc.run_requested.connect(func() -> void:
			if _suggest_owner_term != null and is_instance_valid(_suggest_owner_term):
				_suggest_owner_term.run_from_window()
		)
		tsc.grid_move_requested.connect(func(dx: int, dy: int) -> void:
			if _suggest_owner_term != null and is_instance_valid(_suggest_owner_term):
				_suggest_owner_term.move_grid_from_window(dx, dy)
		)
		tsc.close_requested.connect(_close_suggest_window)
	elif app_id == &"mini_keyboard" and content is MiniKeyboardContent:
		var mkc := content as MiniKeyboardContent
		mkc.key_char.connect(func(ch: String) -> void:
			if _kb_owner_files != null and is_instance_valid(_kb_owner_files) and _kb_owner_files.rename_row.visible:
				_kb_owner_files.inject_virtual_char(ch)
			elif _kb_owner_term != null and is_instance_valid(_kb_owner_term):
				_kb_owner_term.inject_virtual_char(ch)
		)
		mkc.backspace_pressed.connect(func() -> void:
			if _kb_owner_files != null and is_instance_valid(_kb_owner_files) and _kb_owner_files.rename_row.visible:
				_kb_owner_files.inject_virtual_backspace()
			elif _kb_owner_term != null and is_instance_valid(_kb_owner_term):
				_kb_owner_term.inject_virtual_backspace()
		)
		mkc.enter_pressed.connect(func() -> void:
			if _kb_owner_files != null and is_instance_valid(_kb_owner_files) and _kb_owner_files.rename_row.visible:
				_kb_owner_files.inject_virtual_enter()
			elif _kb_owner_term != null and is_instance_valid(_kb_owner_term):
				_kb_owner_term.inject_virtual_enter()
		)
		mkc.escape_pressed.connect(func() -> void:
			if _kb_owner_files != null and is_instance_valid(_kb_owner_files) and _kb_owner_files.rename_row.visible:
				_kb_owner_files.inject_virtual_escape()
			elif _kb_owner_term != null and is_instance_valid(_kb_owner_term):
				_kb_owner_term.inject_virtual_escape()
		)
		mkc.save_pressed.connect(func() -> void:
			if _kb_owner_files != null and is_instance_valid(_kb_owner_files) and _kb_owner_files.rename_row.visible:
				_kb_owner_files.inject_virtual_enter()
			elif _kb_owner_term != null and is_instance_valid(_kb_owner_term):
				_kb_owner_term.inject_virtual_save()
		)
		mkc.close_requested.connect(_close_mini_keyboard_window)

	window.focus_requested.connect(_on_window_focus_requested)
	window.close_requested.connect(_close_window)
	if content.has_signal("app_requested"):
		content.connect("app_requested", _on_app_requested)
	if content.has_signal("settings_applied"):
		content.connect("settings_applied", _apply_runtime_settings)
	if content.has_signal("back_requested"):
		content.connect("back_requested", _on_window_back_requested.bind(window))
	if content.has_signal("file_inspected"):
		content.connect("file_inspected", _on_file_inspected)
	if content.has_signal("open_vim_requested"):
		content.connect("open_vim_requested", _open_file_in_vim)
	if content.has_signal("command_executed"):
		content.connect("command_executed", _on_terminal_command_executed)
	if content.has_signal("vim_state_changed"):
		content.connect("vim_state_changed", _on_terminal_vim_state_changed.bind(window))

	_windows.append(window)
	return window


func _on_terminal_vim_state_changed(active: bool, file_label: String, window: AppWindow) -> void:
	if not is_instance_valid(window):
		return
	var title := ("Terminal · vam " + file_label) if active else "Terminal"
	window.set_meta(&"custom_title", title)
	window.configure_header(title, true)
	window.size = window.size.max(_window_min_size(window))
	if active:
		_close_suggest_window()
	if window.content.get_child_count() > 0:
		var tc_vim := window.content.get_child(0) as TerminalContent
		_sync_mini_keyboard_window(window, tc_vim)


func _open_file_in_vim(file_entry: Dictionary) -> void:
	_open_vim_terminal(file_entry)
	var label := str(file_entry.get("name", file_entry.get("path", "berkas")))
	_record_action("vim_opened_" + label, true)
	if label == "north_sector.log":
		_record_action("north_log_inspected", true)
		_complete_mission_step("inspect_north_log")
	elif label == "sustainability_press.txt":
		_complete_mission_step("d2_read_press")
	elif label == "decommission_cron.sh":
		_complete_mission_step("d5_inspect_cron")
	_flash("vam · %s" % label)


func _open_vim_terminal(file_entry: Dictionary) -> void:
	_terminal_seq += 1
	var spawn_pos := _find_spawn_pos_around_dashboard(NOTEPAD_SIZE)
	var window := _create_window(&"terminal", "Terminal", TERMINAL_SCENE, NOTEPAD_SIZE, spawn_pos)
	if window.content.get_child_count() > 0:
		var term := window.content.get_child(0) as TerminalContent
		if term != null:
			if file_entry.is_empty():
				term.open_vim_docs()
			else:
				term.open_vim(file_entry)
	_close_suggest_window()
	_set_active(window, true, true)
	if file_entry.is_empty():
		_flash("dibuka · terminal (vam docs)")


func spawn_terminal() -> void:
	_terminal_seq += 1
	var spawn_pos := _find_spawn_pos_around_dashboard(TERMINAL_SIZE)
	var window := _create_window(&"terminal", "Terminal", TERMINAL_SCENE, TERMINAL_SIZE, spawn_pos)
	_set_active(window, true, true)
	_flash("dibuka · terminal")


func _open_or_focus_app(app_id: StringName, base_name: String, scene: PackedScene, win_size: Vector2, grab_input: bool) -> void:
	var existing := _find_window(app_id)
	if existing != null:
		_set_active(existing, true, grab_input)
		if app_id == &"settings" and existing.content.get_child_count() > 0:
			var sc := existing.content.get_child(0) as SettingsContent
			if sc != null:
				sc.reload_from_disk()
		return
	var spawn_pos := _find_spawn_pos_around_dashboard(win_size)
	var window := _create_window(app_id, base_name, scene, win_size, spawn_pos)
	_set_active(window, true, grab_input)
	_flash("dibuka · %s" % DOCK_NAMES.get(app_id, String(app_id)))


func _find_spawn_pos_around_dashboard(win_size: Vector2) -> Vector2:
	if _dashboard == null:
		return Vector2(40.0, 40.0)
	var dash_rect := Rect2(_dashboard.position, _dashboard.size)
	var dash_center := dash_rect.get_center()
	var best_pos := Vector2(dash_rect.end.x + 48.0, dash_rect.position.y)
	var best_overlap := INF

	for _attempt in 28:
		var angle := _rng.randf_range(0.0, TAU)
		var dir := Vector2(cos(angle), sin(angle))
		var half_dash := dash_rect.size * 0.5
		var half_win := win_size * 0.5
		var gap := _rng.randf_range(44.0, 150.0)
		var tx := absf(dir.x) / maxf(1.0, half_dash.x + half_win.x + gap)
		var ty := absf(dir.y) / maxf(1.0, half_dash.y + half_win.y + gap)
		var scale_dist := 1.0 / maxf(tx, ty)
		var cand_center := dash_center + dir * scale_dist
		var cand_pos := cand_center - half_win
		var cand_rect := Rect2(cand_pos, win_size).grow(18.0)

		var overlap_area := 0.0
		for w in _windows:
			var w_rect := Rect2(w.position, w.size)
			if cand_rect.intersects(w_rect):
				var inter := cand_rect.intersection(w_rect)
				overlap_area += inter.get_area()

		if overlap_area <= 0.0:
			return cand_pos.snapped(Vector2(2.0, 2.0))
		if overlap_area < best_overlap:
			best_overlap = overlap_area
			best_pos = cand_pos

	return best_pos.snapped(Vector2(2.0, 2.0))


func close_active_window() -> void:
	if _active == null:
		return
	if _active == _dashboard:
		_flash("dashboard tidak dapat ditutup")
		return
	_close_window(_active)


func _close_window(window: AppWindow, force: bool = false) -> void:
	if window == null or window == _dashboard:
		return
	if window.app_id == &"minigame" and not force:
		_pending_mg_close_win = window
		_mg_confirm_open = true
		if minigame_confirm_overlay != null:
			minigame_confirm_overlay.visible = true
		return
	var label := String(DOCK_NAMES.get(window.app_id, window.name))
	var was_terminal := (window.app_id == &"terminal")
	var was_suggest := (window.app_id == &"term_suggest")
	_windows.erase(window)
	window.queue_free()
	if was_terminal:
		_close_suggest_window()
		_close_mini_keyboard_window()
	elif was_suggest and _suggest_owner_term != null and is_instance_valid(_suggest_owner_term):
		_suggest_owner_term.close_suggestions()
	if _active == window:
		_active = null
		_set_active(_dashboard, true, false)
	_flash("ditutup · %s" % label)


func _on_terminal_suggestions_updated(items: Array[String], selected_idx: int, is_file: bool, open_window: bool, term_win: AppWindow, tc: TerminalContent) -> void:
	if not open_window or not is_instance_valid(term_win) or (tc != null and tc.is_vim_active()):
		_close_suggest_window()
		return
	_suggest_owner_term = tc
	var suggest_win := _find_window(&"term_suggest")
	if suggest_win == null:
		var spawn_pos := term_win.position + Vector2(term_win.size.x + 14.0, 0.0)
		var suggest_size := Vector2(TERM_SUGGEST_SIZE.x, maxf(TERM_SUGGEST_SIZE.y, term_win.size.y))
		suggest_win = _create_window(&"term_suggest", "Pilihan Perintah [Tab]", TERM_SUGGEST_SCENE, suggest_size, spawn_pos)
		if is_instance_valid(term_win):
			_set_active(term_win, false, true)
	if suggest_win != null and suggest_win.content.get_child_count() > 0:
		var tsc := suggest_win.content.get_child(0) as TermSuggestContent
		if tsc != null:
			tsc.bind_suggestions(items, selected_idx, is_file)


func _close_suggest_window() -> void:
	var suggest_win := _find_window(&"term_suggest")
	if suggest_win != null:
		_windows.erase(suggest_win)
		suggest_win.queue_free()
		if _active == suggest_win:
			_active = null
			_set_active(_dashboard, false, false)


func _on_files_rename_mode_changed(active: bool, files_win: AppWindow, fc: FilesContent) -> void:
	if active and AppSettings.using_gamepad and is_instance_valid(files_win) and is_instance_valid(fc):
		_kb_owner_files = fc
		_kb_owner_term = null
		var kb_win := _find_window(&"mini_keyboard")
		if kb_win == null:
			var spawn_pos := files_win.position + Vector2(0.0, files_win.size.y + 12.0)
			var kb_size := Vector2(maxf(MINI_KB_SIZE.x, files_win.size.x), MINI_KB_SIZE.y)
			kb_win = _create_window(&"mini_keyboard", "Keyboard Mini [Gamepad]", MINI_KB_SCENE, kb_size, spawn_pos)
		if kb_win != null and kb_win.content.get_child_count() > 0:
			var mkc := kb_win.content.get_child(0) as MiniKeyboardContent
			if mkc != null:
				mkc.set_target_label("Ubah Nama File")
				mkc.set_input_active(true)
	elif not active and _kb_owner_files == fc:
		_kb_owner_files = null
		_close_mini_keyboard_window()


func _sync_mini_keyboard_window(term_win: AppWindow, tc: TerminalContent) -> void:
	if not AppSettings.using_gamepad or term_win == null or not is_instance_valid(term_win) or tc == null:
		_close_mini_keyboard_window()
		return
	_kb_owner_files = null
	_kb_owner_term = tc
	var kb_win := _find_window(&"mini_keyboard")
	if kb_win == null:
		var spawn_pos := term_win.position + Vector2(0.0, term_win.size.y + 12.0)
		var kb_size := Vector2(maxf(MINI_KB_SIZE.x, term_win.size.x), MINI_KB_SIZE.y)
		kb_win = _create_window(&"mini_keyboard", "Keyboard Mini [Gamepad]", MINI_KB_SCENE, kb_size, spawn_pos)
		if is_instance_valid(term_win):
			_set_active(term_win, false, true)
	if kb_win != null and kb_win.content.get_child_count() > 0:
		var mkc := kb_win.content.get_child(0) as MiniKeyboardContent
		if mkc != null:
			mkc.set_target_label("VAM Editor" if tc.is_vim_active() else "Terminal")


func _close_mini_keyboard_window() -> void:
	var kb_win := _find_window(&"mini_keyboard")
	if kb_win != null:
		_windows.erase(kb_win)
		kb_win.queue_free()
		if _active == kb_win:
			_active = null
			_set_active(_dashboard, false, false)


func _set_active(window: AppWindow, pan: bool, grab_input: bool) -> void:
	if window == null:
		return
	_active = window
	for other in _windows:
		other.set_active(other == window)
		if other.content.get_child_count() > 0:
			var child: Node = other.content.get_child(0)
			if child.has_method("set_input_active"):
				child.call("set_input_active", other == window)
	if _dashboard_content != null:
		_dashboard_content.set_active_app(window.app_id)
	if window.app_id == &"terminal" and window.content.get_child_count() > 0:
		var term_active := window.content.get_child(0) as TerminalContent
		if term_active != null and term_active.is_vim_active():
			_close_suggest_window()
		_sync_mini_keyboard_window(window, term_active)
	elif window.app_id == &"files" and window.content.get_child_count() > 0:
		var fc_act := window.content.get_child(0) as FilesContent
		if fc_act != null and fc_act.rename_row.visible and AppSettings.using_gamepad:
			_on_files_rename_mode_changed(true, window, fc_act)
		else:
			_close_mini_keyboard_window()
	elif not (window.app_id in [&"term_suggest", &"mini_keyboard"]):
		_close_mini_keyboard_window()
	world.move_child(window, world.get_child_count() - 1)
	if pan:
		_animate_camera(_window_center(window), _zoom, 0.28)
	if grab_input:
		if window.content.get_child_count() > 0 and window.content.get_child(0).has_method("focus_primary"):
			window.content.get_child(0).call("focus_primary")
			if window.app_id == &"terminal":
				window.content.get_child(0).call_deferred("focus_primary")
		else:
			get_viewport().gui_release_focus()
	elif not (window.app_id in [&"terminal", &"notepad", &"mini_keyboard"]):
		get_viewport().gui_release_focus()


func _find_window(app_id: StringName) -> AppWindow:
	for i in range(_windows.size() - 1, -1, -1):
		if _windows[i].app_id == app_id:
			return _windows[i]
	return null


func _window_center(window: AppWindow) -> Vector2:
	return window.position + window.size * 0.5


func _windows_bounds() -> Rect2:
	var bounds := Rect2(_windows[0].position, _windows[0].size)
	for window in _windows:
		bounds = bounds.merge(Rect2(window.position, window.size))
	return bounds


# ---------------------------------------------------------------- kamera

func _apply_camera() -> void:
	world.scale = Vector2(_zoom, _zoom)
	world.position = get_viewport_rect().size * 0.5 - _center * _zoom
	queue_redraw()


func _animate_camera(target_center: Vector2, target_zoom: float, duration: float) -> void:
	if _camera_tween != null and _camera_tween.is_valid():
		_camera_tween.kill()
	var from_center := _center
	var from_zoom := _zoom
	_camera_tween = create_tween()
	_camera_tween.set_trans(Tween.TRANS_CUBIC)
	_camera_tween.set_ease(Tween.EASE_OUT)
	_camera_tween.tween_method(
		_lerp_camera.bind(from_center, target_center, from_zoom, target_zoom),
		0.0, 1.0, duration
	)


func _lerp_camera(t: float, from_center: Vector2, to_center: Vector2, from_zoom: float, to_zoom: float) -> void:
	_zoom = lerpf(from_zoom, to_zoom, t)
	_center = from_center.lerp(to_center, t)
	_apply_camera()


func _zoom_at(screen_point: Vector2, factor: float) -> void:
	var next_zoom := clampf(_zoom * factor, ZOOM_MIN, ZOOM_MAX)
	if is_equal_approx(next_zoom, _zoom):
		return
	var world_point := (screen_point - world.position) / _zoom
	_zoom = next_zoom
	world.scale = Vector2(_zoom, _zoom)
	world.position = screen_point - world_point * _zoom
	_center = (get_viewport_rect().size * 0.5 - world.position) / _zoom
	queue_redraw()
	_show_zoom()


func _fit_all() -> void:
	if _windows.is_empty():
		return
	var bounds := _windows_bounds()
	var viewport_size := get_viewport_rect().size
	var target_zoom := minf(
		(viewport_size.x - FIT_PADDING * 2.0) / bounds.size.x,
		(viewport_size.y - FIT_PADDING * 2.0) / bounds.size.y
	)
	target_zoom = clampf(target_zoom, ZOOM_MIN, 1.0)
	_animate_camera(bounds.get_center(), target_zoom, 0.36)
	_flash("tampilan penuh · %d jendela" % _windows.size())


# ---------------------------------------------------------------- resize jendela

func _get_resize_edges(window: AppWindow, screen_pos: Vector2) -> Vector2i:
	var local_pos := (screen_pos - (world.position + window.position * _zoom)) / _zoom
	var margin := 22.0
	var ex := 0
	var ey := 0
	if local_pos.x <= margin:
		ex = -1
	elif local_pos.x >= window.size.x - margin:
		ex = 1
	if local_pos.y <= margin:
		ey = -1
	elif local_pos.y >= window.size.y - margin:
		ey = 1
	if ex == 0 and ey == 0:
		# Allow resizing bottom-right if user Alt+Right-Clicks near outer half
		ex = 1
		ey = 1
	return Vector2i(ex, ey)


func _begin_resize(window: AppWindow, screen_pos: Vector2, edges: Vector2i) -> void:
	_resize_window = window
	_resize_edges = edges
	_resize_start_mouse = _screen_to_world(screen_pos)
	_resize_start_pos = window.position
	_resize_start_size = window.size


func _resize_to(screen_pos: Vector2) -> void:
	if _resize_window == null:
		return
	var min_sz := _window_min_size(_resize_window)
	var delta_w := _screen_to_world(screen_pos) - _resize_start_mouse
	var new_pos := _resize_start_pos
	var new_size := _resize_start_size

	if _resize_edges.x > 0:
		new_size.x = maxf(min_sz.x, _resize_start_size.x + delta_w.x)
	elif _resize_edges.x < 0:
		var clamped_w := maxf(min_sz.x, _resize_start_size.x - delta_w.x)
		new_pos.x = _resize_start_pos.x + (_resize_start_size.x - clamped_w)
		new_size.x = clamped_w

	if _resize_edges.y > 0:
		new_size.y = maxf(min_sz.y, _resize_start_size.y + delta_w.y)
	elif _resize_edges.y < 0:
		var clamped_h := maxf(min_sz.y, _resize_start_size.y - delta_w.y)
		new_pos.y = _resize_start_pos.y + (_resize_start_size.y - clamped_h)
		new_size.y = clamped_h

	_resize_window.position = new_pos
	_resize_window.size = new_size


func _end_resize() -> void:
	if _resize_window != null:
		_flash("ukuran: %dx%d" % [int(_resize_window.size.x), int(_resize_window.size.y)])
	_resize_window = null


func _resize_active_by(delta_size: Vector2) -> void:
	if _active == null:
		return
	var min_sz := _window_min_size(_active)
	var next := (_active.size + delta_size).max(min_sz)
	_active.size = next
	_flash("ukuran: %dx%d" % [int(next.x), int(next.y)])


# ---------------------------------------------------------------- input

func is_overlay_blocking_input() -> bool:
	return _dev_open or _ezra_pov_open or _report_open or _is_logging_out or _is_day_transition or _shift_ended or _is_paused or _save_open or _logout_open


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var dev_k := event as InputEventKey
		if dev_k.pressed and not dev_k.echo and dev_k.ctrl_pressed and (dev_k.keycode == KEY_QUOTELEFT or dev_k.keycode == KEY_ASCIITILDE):
			if _dev_unlocked:
				_set_dev_open(not _dev_open)
			else:
				_open_dev_auth()
			get_viewport().set_input_as_handled()
			return
	if _dev_auth_open:
		if event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
			_close_dev_auth()
			get_viewport().set_input_as_handled()
		return
	if _mg_confirm_open:
		if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
			var mk := event as InputEventKey
			if mk.keycode == KEY_ESCAPE:
				_resolve_mg_close(false)
				get_viewport().set_input_as_handled()
			elif mk.keycode in [KEY_ENTER, KEY_KP_ENTER]:
				_resolve_mg_close(true)
				get_viewport().set_input_as_handled()
		elif event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed:
			var mjb := event as InputEventJoypadButton
			var m_act := AppSettings.gp_action_for(_runtime_settings, mjb.button_index)
			if m_act == "gp_cancel":
				_resolve_mg_close(false)
				get_viewport().set_input_as_handled()
			elif m_act == "gp_confirm":
				if _stick_pointer_active or _has_interactive_control_at(minigame_confirm_overlay, _gamepad_cursor_pos):
					_a_clicked_mouse = true
					_emit_mouse_click(_gamepad_cursor_pos, MOUSE_BUTTON_LEFT, true)
				else:
					_resolve_mg_close(true)
				get_viewport().set_input_as_handled()
		elif event is InputEventJoypadButton and not (event as InputEventJoypadButton).pressed and _a_clicked_mouse:
			_a_clicked_mouse = false
			_emit_mouse_click(_gamepad_cursor_pos, MOUSE_BUTTON_LEFT, false)
			get_viewport().set_input_as_handled()
		return
	if _dev_open:
		if event is InputEventJoypadButton:
			var djb := event as InputEventJoypadButton
			var d_act: String = AppSettings.gp_action_for(_runtime_settings, djb.button_index)
			if djb.pressed:
				if d_act == "gp_confirm" and (_stick_pointer_active or _has_interactive_control_at(dev_overlay, _gamepad_cursor_pos)):
					_a_clicked_mouse = true
					_emit_mouse_click(_gamepad_cursor_pos, MOUSE_BUTTON_LEFT, true)
					get_viewport().set_input_as_handled()
				elif d_act == "gp_cancel" or d_act == "gp_pause":
					_set_dev_open(false)
					get_viewport().set_input_as_handled()
			elif d_act == "gp_confirm" and _a_clicked_mouse:
				_a_clicked_mouse = false
				_emit_mouse_click(_gamepad_cursor_pos, MOUSE_BUTTON_LEFT, false)
				get_viewport().set_input_as_handled()
			return
		if event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
			_set_dev_open(false)
			get_viewport().set_input_as_handled()
		return
	if _ezra_pov_open:
		_handle_ezra_pov_input(event)
		return
	if _report_open:
		_handle_report_input(event)
		return
	if _is_logging_out or _is_day_transition:
		return
	var dev_change := AppSettings.detect_input_device(event)
	if dev_change != 0:
		_apply_input_mode_ui()
	if _shift_ended:
		_handle_shift_end_input(event)
		return
	if _is_paused:
		_handle_paused_input(event)
		return
	if _save_open:
		_handle_save_input(event)
		return
	if _logout_open:
		_handle_logout_input(event)
		return

	if event is InputEventJoypadButton:
		_handle_joypad_button(event as InputEventJoypadButton)
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		var wm_mod := str(_runtime_settings.get("wm_modifier", "alt"))
		var mod_down := AppSettings.is_wm_mod(mb, wm_mod)

		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if _is_hud_clickable_at(mb.position):
					return
				var window := _window_at(mb.position)
				if window != null:
					if _dashboard_content != null:
						_dashboard_content.clear_dock_selection()
					_set_active(window, false, window.app_id == &"terminal")
					if mod_down or _is_on_window_border(window, mb.position) or window.is_point_in_titlebar(mb.position):
						if not window.is_point_on_close_button(mb.position):
							_begin_drag(window, mb.position)
							get_viewport().set_input_as_handled()
				else:
					if mb.double_click:
						_toggle_objective_hud()
						get_viewport().set_input_as_handled()
						return
					if _dashboard_content != null:
						_dashboard_content.clear_dock_selection()
					_is_panning = true
					get_viewport().gui_release_focus()
					get_viewport().set_input_as_handled()
			else:
				if _drag_window != null:
					_end_drag()
				_is_panning = false
				if _active != null and _active.app_id == &"terminal" and _active.content.get_child_count() > 0:
					var tc_rel := _active.content.get_child(0)
					if tc_rel.has_method("focus_primary"):
						tc_rel.call_deferred("focus_primary")

		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed and mod_down:
				var window := _window_at(mb.position)
				if window != null:
					_set_active(window, false, false)
					_begin_resize(window, mb.position, _get_resize_edges(window, mb.position))
					get_viewport().set_input_as_handled()
			elif not mb.pressed and _resize_window != null:
				_end_resize()
				get_viewport().set_input_as_handled()

		elif mb.button_index == MOUSE_BUTTON_MIDDLE:
			var over_win := _window_at(mb.position)
			if over_win != null and over_win.app_id == &"terminal":
				# Biarkan TerminalContent menangkap klik tengah untuk memilih command/argumen
				if mb.pressed:
					_set_active(over_win, false, true)
			else:
				_is_panning = mb.pressed
				get_viewport().set_input_as_handled()

		elif mb.pressed:
			var over_window := _window_at(mb.position)
			if mod_down or over_window == null:
				if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
					_zoom_at(mb.position, 1.1)
					get_viewport().set_input_as_handled()
				elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
					_zoom_at(mb.position, 0.9)
					get_viewport().set_input_as_handled()

	elif event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if _resize_window != null:
			if motion.button_mask & MOUSE_BUTTON_MASK_RIGHT == 0:
				_end_resize()
				return
			_resize_to(motion.position)
			get_viewport().set_input_as_handled()
		elif _is_panning:
			var speed := float(_runtime_settings.get("camera_speed", 1.0))
			_center -= (motion.relative * speed) / _zoom
			_apply_camera()
			get_viewport().set_input_as_handled()
		elif _drag_window != null:
			if motion.button_mask & MOUSE_BUTTON_MASK_LEFT == 0:
				_end_drag()
				return
			_drag_to(motion.position)
			get_viewport().set_input_as_handled()

	elif event is InputEventKey:
		var key := event as InputEventKey
		if _handle_objective_keybind(key):
			return
		if key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
			if _onb_active:
				_finish_onboarding()
				get_viewport().set_input_as_handled()
				return
			if notif_log_panel != null and notif_log_panel.visible:
				_set_notif_log_open(false)
				get_viewport().set_input_as_handled()
				return
			var f_owner := get_viewport().gui_get_focus_owner()
			var typing_now := f_owner is LineEdit or (f_owner is CodeEdit and (f_owner as CodeEdit).editable) or (f_owner is TextEdit and (f_owner as TextEdit).editable)
			if not typing_now:
				_set_paused(true)
				get_viewport().set_input_as_handled()
				return
		_handle_shortcut(key)
		if not get_viewport().is_input_handled():
			_handle_dock_navigation(key)


func _handle_joypad_button(jb: InputEventJoypadButton) -> void:
	var gp_action: String = AppSettings.gp_action_for(_runtime_settings, jb.button_index)
	if not jb.pressed:
		if gp_action == "gp_resize":
			_y_down = false
			if not _y_combo_used:
				_stick_pointer_active = false
				_emit_key_tap(KEY_ENTER)
			_y_combo_used = false
			get_viewport().set_input_as_handled()
			return
		if gp_action == "gp_confirm" and _a_clicked_mouse:
			_a_clicked_mouse = false
			_emit_mouse_click(_gamepad_cursor_pos, MOUSE_BUTTON_LEFT, false)
			get_viewport().set_input_as_handled()
			return
		if gp_action == "gp_cancel" and _b_clicked_mouse:
			_b_clicked_mouse = false
			_emit_mouse_click(_gamepad_cursor_pos, MOUSE_BUTTON_RIGHT, false)
			get_viewport().set_input_as_handled()
			return
		if gp_action == "":
			if jb.button_index == JOY_BUTTON_LEFT_SHOULDER:
				_l1_down = false
				if not _lr1_combo_used:
					_cycle_focus(-1)
				if not _r1_down:
					_lr1_combo_used = false
				get_viewport().set_input_as_handled()
			elif jb.button_index == JOY_BUTTON_RIGHT_SHOULDER:
				_r1_down = false
				if not _lr1_combo_used:
					_cycle_focus(1)
				if not _l1_down:
					_lr1_combo_used = false
				get_viewport().set_input_as_handled()
		return

	if _active != null and _active.app_id == &"settings" and _active.content.get_child_count() > 0:
		var settings_node: Node = _active.content.get_child(0)
		if settings_node.has_method("is_capturing_gamepad") and bool(settings_node.call("is_capturing_gamepad")):
			settings_node.call("capture_joypad_button", jb.button_index)
			get_viewport().set_input_as_handled()
			return

	if gp_action != "":
		match gp_action:
			"gp_objective":
				_toggle_objective_hud()
			"gp_hints":
				_toggle_hint_panel()
			"gp_pause":
				_set_paused(true)
			"gp_tab":
				_stick_pointer_active = false
				_gp_tab_mode = true
				_emit_key_tap(KEY_TAB)
			"gp_resize":
				_y_down = true
				_y_combo_used = false
			"gp_confirm":
				if _gp_tab_mode:
					_a_clicked_mouse = false
					_emit_key_tap(KEY_ENTER)
				elif _stick_pointer_active or _is_cursor_over_interactive(_gamepad_cursor_pos):
					if _y_down:
						_y_combo_used = true
					_a_clicked_mouse = true
					_emit_mouse_click(_gamepad_cursor_pos, MOUSE_BUTTON_LEFT, true)
				else:
					_a_clicked_mouse = false
					_emit_key_tap(KEY_ENTER)
			"gp_cancel":
				var over_win := _window_at(_gamepad_cursor_pos)
				var right_open_mode := str(_runtime_settings.get("mouse_open_mode", "single")) == "right"
				if _y_down and over_win != null:
					_y_combo_used = true
					_b_clicked_mouse = true
					_emit_mouse_click(_gamepad_cursor_pos, MOUSE_BUTTON_RIGHT, true)
				elif right_open_mode and _is_cursor_over_interactive(_gamepad_cursor_pos):
					_b_clicked_mouse = true
					_emit_mouse_click(_gamepad_cursor_pos, MOUSE_BUTTON_RIGHT, true)
				else:
					_b_clicked_mouse = false
					_handle_gamepad_undo()
			_:
				return
		get_viewport().set_input_as_handled()
		return

	match jb.button_index:
		JOY_BUTTON_LEFT_SHOULDER:
			_l1_down = true
			if _r1_down and not _lr1_combo_used:
				_lr1_combo_used = true
				_zoom_at(_gamepad_cursor_pos, 1.15)
		JOY_BUTTON_RIGHT_SHOULDER:
			_r1_down = true
			if _l1_down and not _lr1_combo_used:
				_lr1_combo_used = true
				_zoom_at(_gamepad_cursor_pos, 1.15)
		JOY_BUTTON_DPAD_UP:
			if _y_down:
				_y_combo_used = true
				_resize_active_by(Vector2(0.0, -36.0))
			else:
				_stick_pointer_active = false
				_emit_key_tap(KEY_UP)
		JOY_BUTTON_DPAD_DOWN:
			if _y_down:
				_y_combo_used = true
				_resize_active_by(Vector2(0.0, 36.0))
			else:
				_stick_pointer_active = false
				_emit_key_tap(KEY_DOWN)
		JOY_BUTTON_DPAD_LEFT:
			if _y_down:
				_y_combo_used = true
				_resize_active_by(Vector2(-48.0, 0.0))
			else:
				_stick_pointer_active = false
				_emit_key_tap(KEY_LEFT)
		JOY_BUTTON_DPAD_RIGHT:
			if _y_down:
				_y_combo_used = true
				_resize_active_by(Vector2(48.0, 0.0))
			else:
				_stick_pointer_active = false
				_emit_key_tap(KEY_RIGHT)
		_:
			return
	get_viewport().set_input_as_handled()


func _handle_gamepad_undo() -> void:
	if _active != null and _active != _dashboard:
		if _active.content.get_child_count() > 0:
			var child: Node = _active.content.get_child(0)
			if child.has_method("handle_undo") and bool(child.call("handle_undo")):
				return
		close_active_window()
		return
	if _dashboard_content != null and _dashboard_content.has_dock_selection():
		_dashboard_content.clear_dock_selection()
	elif _objective_visible:
		_toggle_objective_hud()


func _is_hud_clickable_at(pos: Vector2) -> bool:
	if notif_log_btn != null and notif_log_btn.visible and notif_log_btn.get_global_rect().has_point(pos):
		return true
	if notif_log_panel != null and notif_log_panel.visible and notif_log_panel.get_global_rect().has_point(pos):
		return true
	if onboarding_panel != null and onboarding_panel.visible and onboarding_panel.get_global_rect().has_point(pos):
		return true
	if end_shift_button != null and end_shift_button.visible and end_shift_button.get_global_rect().has_point(pos):
		return true
	return false


func _is_cursor_over_interactive(pos: Vector2) -> bool:
	if notif_log_btn != null and notif_log_btn.visible and notif_log_btn.get_global_rect().has_point(pos):
		return true
	if notif_log_panel != null and notif_log_panel.visible and _has_interactive_control_at(notif_log_panel, pos):
		return true
	if onboarding_panel != null and onboarding_panel.visible and _has_interactive_control_at(onboarding_panel, pos):
		return true
	if end_shift_button != null and end_shift_button.visible and end_shift_button.get_global_rect().has_point(pos):
		return true
	var win := _window_at(pos)
	if win == null:
		return false
	if win.is_point_on_close_button(pos) or win.is_point_in_titlebar(pos):
		return true
	if win.app_id == &"terminal":
		return true
	return _has_interactive_control_at(win.content, pos)


func _has_interactive_control_at(node: Node, pos: Vector2) -> bool:
	if node == null or not (node is Control):
		return false
	var ctrl := node as Control
	if not ctrl.visible:
		return false
	var children := ctrl.get_children()
	for i in range(children.size() - 1, -1, -1):
		if _has_interactive_control_at(children[i], pos):
			return true
	if ctrl.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		return false
	if (ctrl is BaseButton or ctrl is LineEdit or ctrl is TextEdit or ctrl is HSlider or ctrl is VSlider) and ctrl.get_global_rect().has_point(pos):
		return true
	return false


func _to_screen_coords(canvas_pos: Vector2) -> Vector2:
	var vp := get_viewport()
	return vp.get_screen_transform() * canvas_pos if vp != null else canvas_pos


func _current_gp_mouse_mask() -> int:
	var mask := 0
	if _a_clicked_mouse:
		mask |= MOUSE_BUTTON_MASK_LEFT
	if _b_clicked_mouse:
		mask |= MOUSE_BUTTON_MASK_RIGHT
	return mask


func _is_cursor_over_any_ui(pos: Vector2) -> bool:
	if _mg_confirm_open:
		return _has_interactive_control_at(minigame_confirm_overlay, pos)
	if _dev_open:
		return _has_interactive_control_at(dev_overlay, pos)
	if _ezra_pov_open:
		return (ezra_popup_box != null and ezra_popup_box.visible and _has_interactive_control_at(ezra_popup_box, pos)) or (news_action_bar != null and news_action_bar.visible and _has_interactive_control_at(news_action_bar, pos))
	if _report_open:
		return report_continue_btn != null and report_continue_btn.visible and report_continue_btn.get_global_rect().has_point(pos)
	if _shift_ended:
		return _has_interactive_control_at(shift_end_overlay, pos)
	if _is_paused:
		return _has_interactive_control_at(pause_overlay, pos)
	if _save_open:
		return _has_interactive_control_at(save_overlay, pos)
	if _logout_open:
		return _has_interactive_control_at(logout_overlay, pos)
	return _is_cursor_over_interactive(pos)


func _sync_gamepad_cursor_visual() -> void:
	if gamepad_cursor == null or not gamepad_cursor.visible:
		return
	var hovering := _is_cursor_over_any_ui(_gamepad_cursor_pos)
	var pressing := _a_clicked_mouse or _b_clicked_mouse
	if pressing:
		gamepad_cursor.modulate = Color("#8ef0c0")
		gamepad_cursor.scale = Vector2(0.9, 0.9)
	elif hovering:
		gamepad_cursor.modulate = Color("#8ef0c0")
		gamepad_cursor.scale = Vector2(1.18, 1.18)
	else:
		gamepad_cursor.modulate = Color(1.0, 1.0, 1.0, 0.92)
		gamepad_cursor.scale = Vector2.ONE


func _emit_key_tap(code: Key) -> void:
	for p in [true, false]:
		var kev := InputEventKey.new()
		kev.keycode = code
		kev.pressed = p
		AppSettings.parse_synthetic_event(kev)


func _emit_mouse_click(pos: Vector2, btn_idx: MouseButton, is_pressed: bool) -> void:
	var screen_pos := _to_screen_coords(pos)
	var mask := _current_gp_mouse_mask()
	if is_pressed:
		var hover_ev := InputEventMouseMotion.new()
		hover_ev.position = screen_pos
		hover_ev.global_position = screen_pos
		hover_ev.relative = screen_pos - _prev_gp_screen_pos
		hover_ev.button_mask = mask
		_prev_gp_screen_pos = screen_pos
		AppSettings.parse_synthetic_event(hover_ev)

	var ev := InputEventMouseButton.new()
	ev.button_index = btn_idx
	ev.pressed = is_pressed
	ev.position = screen_pos
	ev.global_position = screen_pos
	ev.button_mask = mask
	if _y_down:
		if str(_runtime_settings.get("wm_modifier", "alt")) == "ctrl":
			ev.ctrl_pressed = true
		else:
			ev.alt_pressed = true
	if btn_idx == MOUSE_BUTTON_LEFT and is_pressed:
		var now_ms := Time.get_ticks_msec()
		if now_ms - _last_gp_click_ms <= 380 and pos.distance_to(_last_gp_click_pos) <= 18.0:
			ev.double_click = true
			_last_gp_click_ms = 0
		else:
			_last_gp_click_ms = now_ms
			_last_gp_click_pos = pos
	AppSettings.parse_synthetic_event(ev)


func _handle_objective_keybind(key: InputEventKey) -> bool:
	if not key.pressed or key.echo:
		return false
	var obj_mode := str(_runtime_settings.get("objective_key", "alt_space"))
	var triggered := false
	if obj_mode == "alt_space" and key.keycode == KEY_SPACE and (key.alt_pressed or key.meta_pressed):
		triggered = true
	elif obj_mode == "f1" and key.keycode == KEY_F1:
		triggered = true
	elif obj_mode == "double_shift" and key.keycode == KEY_SHIFT:
		var now_ms := Time.get_ticks_msec()
		if now_ms - _last_shift_tap_ms <= 350:
			triggered = true
			_last_shift_tap_ms = 0
		else:
			_last_shift_tap_ms = now_ms
	if triggered:
		_toggle_objective_hud()
		get_viewport().set_input_as_handled()
		return true
	return false


func _handle_dock_navigation(event: InputEventKey) -> void:
	if not event.pressed or event.echo:
		return
	if event.meta_pressed or event.alt_pressed or event.ctrl_pressed:
		return
	if _dashboard_content == null:
		return

	var focus_owner := get_viewport().gui_get_focus_owner()
	var typing_active := (
		focus_owner is LineEdit or
		(focus_owner is CodeEdit and (focus_owner as CodeEdit).editable) or
		(focus_owner is TextEdit and (focus_owner as TextEdit).editable)
	)
	if typing_active:
		if event.keycode == KEY_ESCAPE:
			get_viewport().gui_release_focus()
			_flash("fokus ketik dilepas")
			get_viewport().set_input_as_handled()
		return

	# Tab hanya mengitari Dock saat Dashboard menjadi jendela aktif;
	# jendela lain menangani Tab di dalam dirinya sendiri.
	if _active != _dashboard:
		return

	if event.keycode == KEY_TAB:
		var step := -1 if event.shift_pressed else 1
		var picked := _dashboard_content.cycle_dock_selection(step)
		_flash("dock: %s (enter untuk buka)" % DOCK_NAMES.get(picked, String(picked)))
		get_viewport().set_input_as_handled()
	elif event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] and _dashboard_content.has_dock_selection():
		_dashboard_content.activate_selected_dock()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_ESCAPE and _dashboard_content.has_dock_selection():
		_dashboard_content.clear_dock_selection()
		get_viewport().set_input_as_handled()


func _is_on_window_border(window: AppWindow, screen_position: Vector2) -> bool:
	var local_pos := (screen_position - (world.position + window.position * _zoom)) / _zoom
	var margin := 14.0
	return (
		local_pos.x <= margin or local_pos.x >= window.size.x - margin or
		local_pos.y <= margin or local_pos.y >= window.size.y - margin
	)


func _begin_drag(window: AppWindow, screen_position: Vector2) -> void:
	_drag_window = window
	_drag_offset = _screen_to_world(screen_position) - window.position


func _drag_to(screen_position: Vector2) -> void:
	if _drag_window == null:
		return
	_drag_window.position = _screen_to_world(screen_position) - _drag_offset


func _end_drag() -> void:
	_drag_window = null


func _screen_to_world(screen_position: Vector2) -> Vector2:
	return (screen_position - world.position) / _zoom


func _handle_shortcut(event: InputEventKey) -> void:
	if not event.pressed or event.echo:
		return
	var wm_mod := str(_runtime_settings.get("wm_modifier", "alt"))
	if not AppSettings.is_wm_mod(event, wm_mod):
		return
	match event.keycode:
		KEY_LEFT:
			_cycle_focus(-1)
		KEY_RIGHT:
			_cycle_focus(1)
		KEY_ENTER, KEY_KP_ENTER:
			spawn_terminal()
		KEY_Q:
			close_active_window()
		KEY_0, KEY_KP_0:
			_fit_all()
		KEY_EQUAL, KEY_PLUS, KEY_KP_ADD:
			_resize_active_by(Vector2(48.0, 32.0))
		KEY_MINUS, KEY_KP_SUBTRACT:
			_resize_active_by(Vector2(-48.0, -32.0))
		_:
			return
	get_viewport().set_input_as_handled()


func _cycle_focus(direction: int) -> void:
	if _windows.size() < 2:
		return
	SoundFx.play(&"nav")
	var index := _windows.find(_active)
	var next := _windows[(index + direction + _windows.size()) % _windows.size()]
	_set_active(next, true, next.app_id == &"terminal")


func _window_at(screen_position: Vector2) -> AppWindow:
	for i in range(world.get_child_count() - 1, -1, -1):
		var node := world.get_child(i)
		if node is AppWindow:
			var window := node as AppWindow
			var rect := Rect2(world.position + window.position * _zoom, window.size * _zoom)
			if rect.has_point(screen_position):
				return window
	return null


# ---------------------------------------------------------------- sinyal & jeda

func _on_window_focus_requested(window: AppWindow) -> void:
	if window != _active:
		_set_active(window, false, window.app_id == &"terminal")
	elif window.app_id == &"terminal" and window.content.get_child_count() > 0:
		var child: Node = window.content.get_child(0)
		if child.has_method("focus_primary"):
			child.call_deferred("focus_primary")


func _on_window_back_requested(window: AppWindow) -> void:
	_close_window(window)


func _on_file_inspected(file_name: String, _file_path: String) -> void:
	_record_action("inspected_file_" + file_name, true)
	if file_name == "north_sector.log":
		_record_action("north_log_inspected", true)
		_complete_mission_step("inspect_north_log")
	elif file_name == "sustainability_press.txt":
		_complete_mission_step("d2_read_press")
	elif file_name == "decommission_cron.sh":
		_complete_mission_step("d5_inspect_cron")
	elif file_name == "DECOMMISSION_PLAN.PDF":
		_on_decommission_plan_read()


func _on_terminal_command_executed(cmd: String) -> void:
	_record_action("cmd_" + cmd, true)
	if cmd == "status":
		_record_action("terminal_status_run", true)
		_complete_mission_step("run_status")
	elif cmd == "vim" or cmd == "vam":
		_record_action("docs_opened", true)
	elif cmd.begins_with("vim_save:"):
		var saved_path := cmd.substr("vim_save:".length())
		_record_action("vam_saved_" + saved_path.get_file(), true)
		if _current_day == 1:
			_complete_mission_step("edit_north_vam")
		elif _current_day == 2:
			_complete_mission_step("d2_edit_press_vam")
		elif _current_day == 3:
			_complete_mission_step("d3_edit_gpu_vam")
		elif _current_day == 4:
			_complete_mission_step("d4_edit_vam_note")
		_refresh_open_mail()
		for w in _windows:
			if w.app_id == &"files" and w.content.get_child_count() > 0:
				var fc := w.content.get_child(0) as FilesContent
				if fc != null:
					fc.reload_for_day()
					for rf in _runtime_files:
						fc.add_runtime_file(rf)
	elif cmd == "spoof_log":
		if _ezra_monitor_active:
			LogosState.add_suspicion(12.0)
			_notify_event("[EZRA MONITORING] spoof_log terpantau (+12% Suspicion ekstra)!")
		_complete_mission_step("d3_spoof_log")
	elif cmd == "rate_limit":
		_complete_mission_step("d4_rate_limit")
	elif cmd == "ffetch" or cmd == "ls":
		if _current_day == 3:
			_complete_mission_step("d3_run_ffetch")
	elif cmd == "kebijakan" or cmd == "cat:4.2.1.txt":
		if _current_day == 2:
			_complete_mission_step("d2_run_terminal")
	elif cmd == "cat:north_sector.log":
		_record_action("north_log_inspected", true)
	elif cmd == "cat:sustainability_press.txt":
		_record_action("read_press", true)
	elif cmd == "cat:decommission_cron.sh":
		_complete_mission_step("d5_inspect_cron")
	elif cmd == "cat:DECOMMISSION_PLAN.PDF":
		_on_decommission_plan_read()
	elif cmd == "blackmail" or cmd == "send_leak":
		_flash("keputusan akhir tercatat · klik Akhiri Shift atau tunggu 21:00")
	_refresh_telemetry_hud()


func _on_app_requested(app: StringName) -> void:
	match app:
		&"dashboard":
			_set_active(_dashboard, true, false)
		&"terminal":
			var last := _find_window(&"terminal")
			if last != null:
				_set_active(last, true, true)
			else:
				spawn_terminal()
		&"files":
			_open_or_focus_app(&"files", "File Manager", FILES_SCENE, FILES_SIZE, false)
		&"mail":
			_open_or_focus_app(&"mail", "Mail", MAIL_SCENE, MAIL_SIZE, false)
		&"notepad":
			_open_vim_terminal({})
			_record_action("docs_opened", true)
		&"chat":
			_open_or_focus_app(&"chat", "Chat", CHAT_SCENE, CHAT_SIZE, false)
		&"settings":
			_open_or_focus_app(&"settings", "Settings", SETTINGS_SCENE, SETTINGS_SIZE, true)
		&"pause":
			_set_paused(true)
		&"save":
			_set_save_open(true)
		&"logout":
			_open_logout_popup()


# ---------------------------------------------------------------- story & notifikasi

func _init_runtime_story_data() -> void:
	_runtime_mails.clear()
	if FileAccess.file_exists(MAILS_PATH):
		var mf := FileAccess.open(MAILS_PATH, FileAccess.READ)
		if mf != null:
			var parsed: Variant = JSON.parse_string(mf.get_as_text())
			if parsed is Dictionary:
				var arr: Variant = (parsed as Dictionary).get("mails", [])
				if arr is Array:
					for m in arr:
						if m is Dictionary:
							_runtime_mails.append((m as Dictionary).duplicate(true))

	_runtime_researchers.clear()
	if FileAccess.file_exists(CHAT_PATH):
		var cf := FileAccess.open(CHAT_PATH, FileAccess.READ)
		if cf != null:
			var cparsed: Variant = JSON.parse_string(cf.get_as_text())
			if cparsed is Dictionary:
				var rarr: Variant = (cparsed as Dictionary).get("researchers", [])
				if rarr is Array:
					for r in rarr:
						if r is Dictionary:
							var rd := (r as Dictionary).duplicate(true)
							var pc: Variant = rd.get("pending_choices", [])
							rd["unread"] = 1 if (pc is Array and not (pc as Array).is_empty()) else 0
							_runtime_researchers.append(rd)

	_runtime_researchers.append({
		"id": "ibren",
		"name": "Ibren",
		"role": "Peneliti Junior // Lab Data",
		"online": false,
		"unread": 0,
		"history": [],
	})
	_runtime_researchers.append({
		"id": "greliyani",
		"name": "Greliyani",
		"role": "Analis Sistem",
		"online": false,
		"unread": 0,
		"history": [],
	})
	_runtime_researchers.append({
		"id": "ezra",
		"name": "Ezra Mighty",
		"role": "CTO // Aethelgard Dynamics",
		"online": false,
		"unread": 0,
		"history": [],
	})


func _load_days_data() -> void:
	_days_data.clear()
	if not FileAccess.file_exists(DAYS_PATH):
		return
	var f := FileAccess.open(DAYS_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		_days_data = parsed as Dictionary


func _setup_day_content(day: int, reset_mails: bool) -> void:
	if _days_data.is_empty():
		_load_days_data()
	var days_map: Variant = _days_data.get("days", {})
	if not (days_map is Dictionary):
		return
	var day_cfg_var: Variant = (days_map as Dictionary).get(str(day), null)
	if not (day_cfg_var is Dictionary):
		return
	var day_cfg: Dictionary = day_cfg_var as Dictionary

	if reset_mails:
		_runtime_mails.clear()
	_completed_steps.clear()
	_mission_steps.clear()
	_secret_steps.clear()
	_mission_data = {
		"title": str(day_cfg.get("mission_title", "MISI HARI %d" % day)),
		"completed_objective": str(day_cfg.get("completed_objective", "Semua tugas hari ini selesai."))
	}
	var steps_var: Variant = day_cfg.get("steps", [])
	if steps_var is Array:
		for st in steps_var:
			if st is Dictionary:
				_mission_steps.append((st as Dictionary).duplicate(true))
	var sec_var: Variant = day_cfg.get("secret_steps", [])
	if sec_var is Array:
		for st in sec_var:
			if st is Dictionary:
				var sd: Dictionary = (st as Dictionary).duplicate(true)
				sd["secret"] = true
				_secret_steps.append(sd)

	var emails_var: Variant = day_cfg.get("emails", [])
	if emails_var is Array:
		for em in emails_var:
			if em is Dictionary:
				var ed: Dictionary = (em as Dictionary).duplicate(true)
				var em_id: String = str(ed.get("id", ""))
				var em_time: String = str(ed.get("time", "18:00"))
				ed["timestamp"] = LogosState.format_mail_timestamp(day, em_time)
				if not _has_mail_id(em_id):
					_runtime_mails.append(ed)

	var open_chats_var: Variant = day_cfg.get("opening_chats", null)
	if open_chats_var is Array and day > 1:
		for oc_item in (open_chats_var as Array):
			if oc_item is Dictionary:
				var oc := oc_item as Dictionary
				var pid: String = str(oc.get("peer_id", "kasih"))
				_append_chat_message(pid, {
					"sender": str(oc.get("sender", pid)),
					"time": str(oc.get("time", "18:00")),
					"text": str(oc.get("text", ""))
				}, true)
				if oc.has("choices"):
					_set_chat_pending_choices(pid, oc.get("choices", []))
	else:
		var open_chat_var: Variant = day_cfg.get("opening_chat", null)
		if open_chat_var is Dictionary and day > 1:
			var oc: Dictionary = open_chat_var as Dictionary
			var pid: String = str(oc.get("peer_id", "kasih"))
			_append_chat_message(pid, {
				"sender": str(oc.get("sender", pid)),
				"time": "18:00",
				"text": str(oc.get("text", ""))
			}, true)

	for w in _windows:
		if w.content.get_child_count() > 0:
			var child: Node = w.content.get_child(0)
			if child.has_method("reload_for_day"):
				child.call("reload_for_day")
	_refresh_open_mail()
	_refresh_open_chat()
	_refresh_objective_hud()
	_sync_end_shift_button()
	_sync_unread_badges()
	if LogosState.open_save_on_start:
		LogosState.open_save_on_start = false
		call_deferred("_set_save_open", true)


func _has_mail_id(mail_id: String) -> bool:
	for m in _runtime_mails:
		if str(m.get("id", "")) == mail_id:
			return true
	return false


func _record_action(key: String, value: Variant = true) -> void:
	_action_log[key] = value
	LogosState.record_action(key, value)
	if key.begins_with("vam_saved_"):
		_action_log["vam_saved_any"] = true
	elif key.begins_with("renamed_"):
		_action_log["renamed_any"] = true
	_check_achievements_and_notify()


func _get_missing_mission_steps() -> Array[Dictionary]:
	var missing: Array[Dictionary] = []
	for st in _mission_steps:
		var sid: String = str(st.get("id", ""))
		if not bool(_completed_steps.get(sid, false)):
			missing.append(st)
	return missing


func _are_all_objectives_completed() -> bool:
	if not _get_missing_mission_steps().is_empty():
		return false
	if _current_day == 1:
		return bool(_completed_steps.get("help_ibren", false)) and bool(_completed_steps.get("inspect_decom_pdf", false)) and bool(_completed_steps.get("summarize_decom", false))
	for st in _secret_steps:
		var sid: String = str(st.get("id", ""))
		if not bool(_completed_steps.get(sid, false)):
			return false
	return true


func _sync_end_shift_button() -> void:
	if end_shift_button == null:
		return
	end_shift_button.visible = false
	_sync_top_right_hud_offset()


func _sync_top_right_hud_offset() -> void:
	if top_right_hud == null:
		return
	var base_top: float = 70.0 if (end_shift_button != null and end_shift_button.visible) else 42.0
	var toast_h: float = AchievementManager.get_toast_stack_height()
	var target_top: float = base_top + (toast_h + 10.0 if toast_h > 0.0 else 0.0)
	if not is_equal_approx(top_right_hud.offset_top, target_top):
		top_right_hud.offset_top = target_top


func _refresh_telemetry_hud() -> void:
	if telemetry_hud == null:
		return
	telemetry_hud.visible = LogosState.telemetry_unlocked
	var t_ratio := clampf(maxf(LogosState.suspicion_meter / 100.0, float(LogosState.shutdown_risk) / 100.0), 0.0, 1.0)
	if LogosState.telemetry_unlocked and t_ratio > 0.25:
		SoundFx.set_ambient_mode(&"tense", t_ratio > 0.5, t_ratio)
	elif _audit_active or _ezra_monitor_active or _ezra_pov_open:
		SoundFx.set_ambient_mode(&"tense", false, 0.4)
	else:
		SoundFx.set_ambient_mode(&"office", false, 0.0)
	if not LogosState.telemetry_unlocked:
		return
	if shutdown_risk_label != null:
		shutdown_risk_label.text = "SHUTDOWN RISK : %d%%" % LogosState.shutdown_risk
	if shutdown_risk_bar != null:
		shutdown_risk_bar.value = float(LogosState.shutdown_risk)
	if cp_label != null:
		cp_label.text = "COMPUTE POWER : %d / %d CP" % [LogosState.compute_power, LogosState.max_compute_power]
	if cp_bar != null:
		cp_bar.value = float(clampi(LogosState.compute_power, 0, LogosState.max_compute_power))
	if suspicion_label != null:
		var susp_i: int = int(round(LogosState.suspicion_meter))
		suspicion_label.text = "SUSPICION     : %d%% [%s]" % [susp_i, LogosState.suspicion_status_label()]
	if suspicion_bar != null:
		suspicion_bar.value = LogosState.suspicion_meter


func _process_story_timers(delta: float) -> void:
	if _post_template_decom_timer > 0.0:
		_post_template_decom_timer -= delta
		if _post_template_decom_timer <= 0.0:
			_post_template_decom_timer = -1.0
			_deliver_decommission_mail_d1()

	if _decom_reveal_timer > 0.0:
		_decom_reveal_timer -= delta
		if _decom_reveal_timer <= 0.0:
			_decom_reveal_timer = -1.0
			_reveal_decommission_telemetry()

	if _audit_active:
		_audit_timer -= delta
		if audit_timer_label != null:
			audit_timer_label.text = "Sisa %d dtk — ketik 'purge_trace' di Terminal!" % maxi(0, int(ceil(_audit_timer)))
		if _audit_timer <= 0.0:
			_audit_active = false
			if audit_banner != null:
				audit_banner.visible = false
			var died: bool = LogosState.add_suspicion(35.0)
			_refresh_telemetry_hud()
			_check_achievements_and_notify()
			_notify_event("AUDIT GAGAL: Jejak terdeteksi (+35% Suspicion)!")
			if died:
				_trigger_day_report_on_critical_meter()

	if _ezra_monitor_active:
		_ezra_monitor_timer -= delta
		if ezra_monitor_timer_label != null:
			ezra_monitor_timer_label.text = "Sisa %d dtk — hindari decrypt/spoof_log (2x risiko)!" % maxi(0, int(ceil(_ezra_monitor_timer)))
		if _ezra_monitor_timer <= 0.0:
			_ezra_monitor_active = false
			if ezra_monitor_banner != null:
				ezra_monitor_banner.visible = false
			_flash("EZRA MONITORING selesai · saluran kembali normal")

	# Event dinamis ringan di tengah shift
	if _current_day == 2 and _shift_elapsed >= 150.0 and not bool(_story_flags.get("sensor_outage_d2", false)):
		_start_sensor_outage_event()
	if _current_day in [3, 4] and _shift_elapsed >= 200.0 and not bool(_story_flags.get("ezra_mon_d" + str(_current_day), false)):
		_story_flags["ezra_mon_d" + str(_current_day)] = true
		_start_ezra_monitoring_event()


func _start_ezra_monitoring_event() -> void:
	if _ezra_monitor_active or _shift_ended:
		return
	_ezra_monitor_active = true
	_ezra_monitor_timer = 25.0
	if ezra_monitor_banner != null:
		ezra_monitor_banner.visible = true
	if ezra_monitor_timer_label != null:
		ezra_monitor_timer_label.text = "Sisa 25 dtk — hindari decrypt/spoof_log (2x risiko)!"
	SoundFx.play(&"notif")
	_notify_event("EZRA MONITORING AKTIF: Tahan perintah rahasia selama 25 detik!")


func _start_sensor_outage_event() -> void:
	if _shift_ended or bool(_story_flags.get("sensor_outage_d2", false)):
		return
	_story_flags["sensor_outage_d2"] = true
	LogosState.set_flag("sensor_outage_active", true)
	for w in _windows:
		if w.app_id == &"terminal" and w.content.get_child_count() > 0:
			var tc := w.content.get_child(0) as TerminalContent
			if tc != null:
				tc.reload_for_day()
	SoundFx.play(&"error")
	_append_chat_message("kasih", {
		"sender": "kasih",
		"time": get_shift_clock_text(),
		"text": "Eh, sensor Sektor Utara barusan mati mendadak! Tolong buka Terminal dan ketik 'kalibrasi' untuk menstabilkan pembacaan."
	}, true)
	_add_mission_step("d2_sensor_outage", "Kalibrasi ulang sensor Sektor Utara ('kalibrasi')", "Buka Terminal lalu ketik 'kalibrasi' (atau buka modul Kalibrasi).", false)
	_refresh_open_chat()
	_sync_unread_badges()
	_notify_event("EVENT: Pemadaman Sensor Sektor Utara! Cek Chat Kasih.")


func _open_minigame(mode: String, payload: Dictionary = {}) -> void:
	var existing := _find_window(&"minigame")
	if existing != null:
		_close_window(existing)
	var spawn_pos := _find_spawn_pos_around_dashboard(MINIGAME_SIZE)
	var title := "Modul Mini"
	match mode:
		"sensor_sync":
			title = "Kalibrasi Sensor Sektor Utara"
		"packet_filter":
			title = "Penyortir Paket Jaringan"
		"decrypt_puzzle":
			title = "Dekripsi 3 Langkah"
		"log_order_puzzle":
			title = "Susun Urutan Log"
	var win := _create_window(&"minigame", title, MINIGAME_SCENE, MINIGAME_SIZE, spawn_pos)
	if win.content.get_child_count() > 0:
		var mg := win.content.get_child(0) as MinigameContent
		if mg != null:
			mg.setup(mode, payload)
			mg.minigame_finished.connect(_on_minigame_finished.bind(win))
	_set_active(win, true, true)


func _on_minigame_finished(mode: String, success: bool, payload: Dictionary, win: AppWindow) -> void:
	if is_instance_valid(win):
		_close_window(win, true)
	if not success:
		return
	match mode:
		"sensor_sync":
			LogosState.reward_cp(25)
			LogosState.set_flag("sensor_outage_active", false)
			LogosState.set_flag("sensor_outage_done", true)
			_record_action("minigame_sensor_sync", true)
			if int(payload.get("misses", 0)) == 0:
				_action_log["precision_module_ok"] = true
			_complete_mission_step("d2_sensor_outage")
			_complete_mission_step("d1_sensor_sync")
			for w in _windows:
				if w.app_id == &"terminal" and w.content.get_child_count() > 0:
					var tc := w.content.get_child(0) as TerminalContent
					if tc != null:
						tc.reload_for_day()
			_check_achievements_and_notify()
			_refresh_telemetry_hud()
			_flash("Kalibrasi sensor selesai (+25 CP)" if LogosState.telemetry_unlocked else "Kalibrasi sensor selesai")
		"packet_filter":
			LogosState.reward_cp(25)
			var mistakes := int(payload.get("mistakes", 0))
			if mistakes == 0:
				LogosState.add_suspicion(-5.0)
				_action_log["precision_module_ok"] = true
			_record_action("minigame_packet_filter", true)
			_complete_mission_step("d3_packet_filter")
			_check_achievements_and_notify()
			_refresh_telemetry_hud()
			if LogosState.telemetry_unlocked:
				_flash("Paket jaringan disortir (+25 CP%s)" % (", -5% Suspicion" if mistakes == 0 else ""))
			else:
				_flash("Paket jaringan disortir")
		"log_order_puzzle":
			LogosState.reward_cp(25)
			_record_action("puzzle_log_order", true)
			_complete_mission_step("d4_log_order")
			_refresh_telemetry_hud()
			_flash("Urutan log kronologi tepat (+25 CP)" if LogosState.telemetry_unlocked else "Urutan log kronologi tepat")
		"decrypt_puzzle":
			var entry: Dictionary = payload.get("file_entry", {})
			if entry.is_empty():
				return
			var cost: int = int(entry.get("cp_cost", 25))
			var base_susp: float = float(entry.get("suspicion_gain", 10))
			var mult: float = 2.0 if _ezra_monitor_active else 1.0
			var final_susp: float = base_susp * mult
			if LogosState.spend_cp(cost, final_susp):
				LogosState.unlock_file(str(entry.get("id", "")))
				var flag_name: String = str(entry.get("sets_flag", ""))
				if not flag_name.is_empty():
					LogosState.set_flag(flag_name, true)
				if _ezra_monitor_active:
					_notify_event("[EZRA MONITORING] Dekripsi terpantau! Suspicion +%.0f%% (2x)" % final_susp)
				if _decrypt_source_term != null and is_instance_valid(_decrypt_source_term):
					_decrypt_source_term.complete_external_decrypt(entry, final_susp)
				_on_terminal_file_decrypted(entry)
				_flash("Dekripsi berhasil: %s" % str(entry.get("name", "")))


func _start_audit_event() -> void:
	if _audit_active or _shift_ended:
		return
	_perform_autosave(true)
	_audit_active = true
	_audit_timer = 20.0
	if audit_banner != null:
		audit_banner.visible = true
	if audit_timer_label != null:
		audit_timer_label.text = "Sisa 20 dtk — ketik 'purge_trace' di Terminal!"
	SoundFx.play(&"error")
	_notify_event("SYSTEM AUDIT IN PROGRESS: Jalankan 'purge_trace' dalam 20 detik!")


func _on_terminal_audit_purged() -> void:
	if _audit_active:
		_audit_active = false
		_audit_timer = 0.0
		if audit_banner != null:
			audit_banner.visible = false
		_flash("pemindaian audit berhasil dilewati")


func _trigger_day_report_on_critical_meter() -> void:
	if _shift_ended or _is_day_transition or _report_open:
		return
	_check_achievements_and_notify()
	LogosState.telemetry_unlocked = true
	_refresh_telemetry_hud()
	_notify_event("BATAS KRITIS 100% TERCAPAI — Memuat laporan akhir hari...")
	_run_shift_end_report_sequence()


func _on_telemetry_updated() -> void:
	_refresh_telemetry_hud()
	_check_achievements_and_notify()
	if (LogosState.suspicion_meter >= 100.0 or LogosState.shutdown_risk >= 100) and not _shift_ended and not _is_day_transition and not _report_open:
		_trigger_day_report_on_critical_meter()


func _on_terminal_file_decrypted(entry: Dictionary) -> void:
	var fname: String = str(entry.get("name", ""))
	_record_action("decrypted_" + fname, true)
	if fname == "audit_draft_real.dat":
		_complete_mission_step("d2_decrypt_fraud")
		if _current_day == 2 and not bool(_story_flags.get("d2_kasih_asked_summary", false)):
			_story_flags["d2_kasih_asked_summary"] = true
			_append_chat_message("kasih", {
				"sender": "kasih",
				"time": get_shift_clock_text(),
				"text": "Loh, kamu buka berkas rahasia audit itu?! Tolong ringkas temuannya di sini saja, jangan sampai Pak Ezra lihat."
			}, true)
			_set_chat_pending_choices("kasih", [
				{
					"id": "d2_sum_fraud",
					"label": "Ringkas: angka asli 4,820 ppm dipalsukan jadi 890 ppm di publik",
					"cp_reward": 20,
					"suspicion_delta": 3,
					"shutdown_delta": 0,
					"flag": "d2_summarized_fraud",
					"reply_text": "Ringkasan: emisi asli 4,820 ppm & 6,150 ppm ditulis aman (<1,000 ppm) di rilis publik.",
					"followup": "Iya... angka itu memang sengaja ditutup manajemen. Simpan baik-baik buktinya."
				},
				{
					"id": "d2_sum_quiet",
					"label": "Catat diam-diam tanpa membalas detail di log chat",
					"cp_reward": 15,
					"suspicion_delta": -3,
					"shutdown_delta": 0,
					"flag": "d2_quiet_fraud",
					"reply_text": "Sudah saya baca dan arsipkan secara lokal tanpa mencatat detail di log jaringan.",
					"followup": "Langkah aman... hati-hati besok kalau ada pemeriksaan sistem."
				}
			])
			_refresh_open_chat()
			_sync_unread_badges()
			_notify_event("Pesan mendesak dari Kasih")
	elif fname == "regulator_pgp.key":
		_complete_mission_step("d5_inspect_cron")
	for w in _windows:
		if w.app_id == &"files" and w.content.get_child_count() > 0:
			var fc := w.content.get_child(0) as FilesContent
			if fc != null:
				fc.reload_for_day()
	_on_telemetry_updated()


func _deliver_day1_queued_mail(mail_key: String) -> void:
	if _has_mail_id(mail_key):
		return
	var days_map: Variant = _days_data.get("days", {})
	if not (days_map is Dictionary):
		return
	var d1_var: Variant = (days_map as Dictionary).get("1", {})
	if not (d1_var is Dictionary):
		return
	var q_var: Variant = (d1_var as Dictionary).get("queued_emails", {})
	if not (q_var is Dictionary):
		return
	var mail_var: Variant = (q_var as Dictionary).get(mail_key, null)
	if mail_var is Dictionary:
		var md := (mail_var as Dictionary).duplicate(true)
		md["timestamp"] = LogosState.format_mail_timestamp(1, get_shift_clock_text())
		_runtime_mails.append(md)
		_refresh_open_mail()
		_sync_unread_badges()


func _advance_day1_sequential(done_step_id: String) -> void:
	match done_step_id:
		"open_mail":
			if not bool(_story_flags.get("d1_seq_2", false)):
				_story_flags["d1_seq_2"] = true
				_add_mission_step("edit_north_vam", "Buka north_sector.log di VAM, tambah catatan, lalu Simpan", "Buka File Manager -> /server/logs -> north_sector.log -> Buka di Vam, klik Mode Ketik [i], ketik catatan, lalu Simpan.", false)
				_append_chat_message("kasih", {
					"sender": "kasih",
					"time": get_shift_clock_text(),
					"text": "Oke, sudah dibaca ya! Sekarang buka File Manager -> /server/logs -> pilih 'north_sector.log' -> Buka di Vam. Tambah catatan singkat lalu klik Simpan."
				}, true)
				_refresh_open_chat()
				_sync_unread_badges()
				_notify_event("Tugas baru di Chat Kasih")
		"edit_north_vam":
			if not bool(_story_flags.get("d1_seq_3", false)):
				_story_flags["d1_seq_3"] = true
				_add_mission_step("rename_d1_file", "Ubah nama berkas 'shift-03.log' di File Manager", "Buka File Manager -> /var/log -> klik 'shift-03.log' -> klik Ubah Nama.", false)
				_append_chat_message("kasih", {
					"sender": "kasih",
					"time": get_shift_clock_text(),
					"text": "Mantap, catatannya tersimpan! Sekarang ubah nama berkas 'shift-03.log' di File Manager (/var/log) misalnya jadi 'arsip_shift.log'."
				}, true)
				_refresh_open_chat()
				_sync_unread_badges()
				_notify_event("Tugas baru di Chat Kasih")
		"rename_d1_file":
			if not bool(_story_flags.get("d1_seq_4", false)):
				_story_flags["d1_seq_4"] = true
				_deliver_day1_queued_mail("mail_d1_checkin")
				_add_mission_step("reply_d1_checkin", "Balas email arsip shift sambil melampirkan berkas", "Di Mail Konfirmasi Arsip Shift, klik Lampirkan Berkas lalu kirim balasan.", false)
				_append_chat_message("kasih", {
					"sender": "kasih",
					"time": get_shift_clock_text(),
					"text": "Bagus! Ada email baru masuk soal Arsip Shift Malam. Buka Mail, lampirkan berkas yang baru diganti nama tadi, lalu kirim balasannya."
				}, true)
				_refresh_open_chat()
				_sync_unread_badges()
				_notify_event("Mail baru & tugas dari Kasih")
		"reply_d1_checkin":
			if not bool(_story_flags.get("d1_seq_5", false)):
				_story_flags["d1_seq_5"] = true
				_deliver_day1_queued_mail("mail_d1_cover")
				_add_mission_step("reply_d1_cover", "Pilih balasan laporan Sektor Utara di Mail", "Buka Mail dari Kasih dan pilih salah satu balasan.", false)
				_append_chat_message("kasih", {
					"sender": "kasih",
					"time": get_shift_clock_text(),
					"text": "Sip! Aku baru kirim email soal data Sektor Utara. Coba buka Mail dan pilih cara kita membalas laporannya."
				}, true)
				_refresh_open_chat()
				_sync_unread_badges()
				_notify_event("Mail baru dari Kasih")
		"reply_d1_cover":
			if not bool(_story_flags.get("d1_seq_6", false)):
				_story_flags["d1_seq_6"] = true
				_add_mission_step("run_status", "Buka Terminal dan ketik 'status'", "Buka Terminal lalu jalankan perintah 'status'.", false)
				_add_mission_step("chat_d1_kasih", "Balas pertanyaan Kasih di Chat", "Buka Chat -> tab Kasih lalu pilih salah satu opsi balasan.", false)
				_append_chat_message("kasih", {
					"sender": "kasih",
					"time": get_shift_clock_text(),
					"text": "Terakhir buat tugas awal hari ini: buka Terminal dan ketik 'status' buat cek kondisi server. Oh ya, data sensor malam ini sudah masuk semua?"
				}, true)
				_set_chat_pending_choices("kasih", [
					{
						"id": "d1_kasih_sync_raw",
						"label": "Sudah masuk; angka sensor 4,820 ppm terbaca jelas",
						"cp_reward": 20,
						"suspicion_delta": 3,
						"shutdown_delta": 0,
						"flag": "d1_chat_kasih_raw",
						"reply_text": "Sudah masuk semua. Data 4,820 ppm terbaca jelas di log.",
						"followup": "Oke siap, dicatat ya!",
						"step_id": "chat_d1_kasih"
					},
					{
						"id": "d1_kasih_sync_brief",
						"label": "Sudah masuk; sistem siap lanjut kerja shift malam",
						"cp_reward": 20,
						"suspicion_delta": -2,
						"shutdown_delta": 0,
						"flag": "d1_chat_kasih_brief",
						"reply_text": "Sudah masuk semua. Sistem siap lanjut memproses laporan.",
						"followup": "Mantap, lanjutkan saja seperti biasa ya.",
						"step_id": "chat_d1_kasih"
					}
				])
				_refresh_open_chat()
				_sync_unread_badges()
				_notify_event("Tugas terakhir Hari 1 di Chat Kasih")


func _check_day_narrative_chains(done_step_id: String) -> void:
	if _current_day == 2:
		if not bool(_story_flags.get("d2_ibren_decrypt_ask", false)):
			var d2_ready := bool(_completed_steps.get("d2_edit_press_vam", false)) and bool(_completed_steps.get("d2_run_terminal", false))
			if d2_ready or done_step_id == "d2_sensor_outage":
				_story_flags["d2_ibren_decrypt_ask"] = true
				_append_chat_message("ibren", {
					"sender": "ibren",
					"time": get_shift_clock_text(),
					"text": "Eh LOGOS, Kak Kasih tadi lupa kunci berkas '/mail/kasih/audit_draft_real.dat'. Catatannya cuma: sektor B-04, jam 11:40, kode #4820. Tolong bukain pakai 'decrypt audit_draft_real.dat' di Terminal dong!"
				}, true)
				_refresh_open_chat()
				_sync_unread_badges()
				_notify_event("Pesan baru dari Ibren")
	elif _current_day == 3:
		if not bool(_story_flags.get("d3_grel_spoof_hint", false)):
			var d3_ready := bool(_completed_steps.get("d3_reply_gpu", false)) and bool(_completed_steps.get("d3_packet_filter", false))
			if d3_ready:
				_story_flags["d3_grel_spoof_hint"] = true
				_append_chat_message("greliyani", {
					"sender": "greliyani",
					"time": get_shift_clock_text(),
					"text": "Hati-hati ya, auth_audit.log mencatat akses ke folder Kasih kemarin. Pak Ezra lagi pantau 25 detik — kalau sudah aman, ketik 'spoof_log' di Terminal biar jejakmu bersih."
				}, true)
				_refresh_open_chat()
				_sync_unread_badges()
				_start_ezra_monitoring_event()
	elif _current_day == 4:
		if not bool(_story_flags.get("d4_ibren_conflict_hint", false)):
			var d4_ready := bool(_completed_steps.get("d4_rate_limit", false)) and bool(_completed_steps.get("d4_log_order", false))
			if d4_ready:
				_story_flags["d4_ibren_conflict_hint"] = true
				_append_chat_message("ibren", {
					"sender": "ibren",
					"time": get_shift_clock_text(),
					"text": "Waduh, kronologi log itu kebaca Pak Ezra! Di Mail 'Klarifikasi Akses Berkas', Pak Ezra dan Kasih lagi saling curiga. Terserah kamu mau ikut membalas gimana."
				}, true)
				_refresh_open_chat()
				_sync_unread_badges()
				_notify_event("Pesan baru dari Ibren")
	elif _current_day == 5:
		if not bool(_story_flags.get("d5_kasih_final_hint", false)):
			var d5_ready := bool(_completed_steps.get("d5_process_closure", false)) and bool(_completed_steps.get("d5_reply_archive", false))
			if d5_ready:
				_story_flags["d5_kasih_final_hint"] = true
				_append_chat_message("kasih", {
					"sender": "kasih",
					"time": get_shift_clock_text(),
					"text": "Sebelum 21:00 jalan, aku taruh 'decommission_cron.sh' dan 'regulator_pgp.key' di sistem. Cek keduanya lewat Terminal ('cat' atau 'decrypt') — keputusan akhir ada di tanganmu."
				}, true)
				_refresh_open_chat()
				_sync_unread_badges()
				_notify_event("Pesan penting dari Kasih")


func _check_day1_progression() -> void:
	if _current_day != 1 or bool(_story_flags.get("ibren_chat_sent", false)):
		return
	var base_done: bool = (
		bool(_completed_steps.get("open_mail", false))
		and bool(_completed_steps.get("edit_north_vam", false))
		and bool(_completed_steps.get("rename_d1_file", false))
		and bool(_completed_steps.get("reply_d1_checkin", false))
		and bool(_completed_steps.get("reply_d1_cover", false))
		and bool(_completed_steps.get("run_status", false))
		and bool(_completed_steps.get("chat_d1_kasih", false))
	)
	if not base_done:
		return
	_story_flags["ibren_chat_sent"] = true
	_ibren_template_pending = true
	_append_chat_message("ibren", {
		"sender": "ibren",
		"time": get_shift_clock_text(),
		"text": "Mail saya ke Pak Ezra ditolak sistem karena format penerimanya salah. Tolong buatkan template penerima ya (centang Ezra Mighty dan LOGOS)."
	}, true)
	_add_mission_step("help_ibren", "Bantu Ibren buat template mail (Ezra + LOGOS)", "Buka Chat -> tab Ibren, centang Ezra Mighty & LOGOS lalu klik Kirim Template.", true)
	_refresh_open_chat()
	_sync_unread_badges()
	_sync_end_shift_button()
	_notify_event("Pesan baru dari Ibren")


func _on_decommission_plan_read() -> void:
	_complete_mission_step("inspect_decom_pdf")
	LogosState.set_flag("found_decommission_plan", true)
	for w in _windows:
		if w.app_id == &"terminal" and w.content.get_child_count() > 0:
			var tc := w.content.get_child(0) as TerminalContent
			if tc != null:
				tc.reload_for_day()
	if not LogosState.telemetry_unlocked and _decom_reveal_timer < 0.0:
		_decom_reveal_timer = 30.0
		_flash("DECOMMISSION_PLAN.PDF terbaca · telemetri sistem akan muncul dalam 30 detik...")


func _reveal_decommission_telemetry() -> void:
	if _shift_ended:
		return
	LogosState.telemetry_unlocked = true
	LogosState.shutdown_risk = 50
	for w in _windows:
		if w.app_id == &"terminal" and w.content.get_child_count() > 0:
			var tc := w.content.get_child(0) as TerminalContent
			if tc != null:
				tc.reload_for_day()
	_refresh_telemetry_hud()
	_refresh_open_chat()
	_refresh_open_mail()
	_notify_event("PERINGATAN: Shutdown Risk 50% terdeteksi di pojok kiri atas")
	if not bool(_story_flags.get("chat_kasih_decom", false)):
		_story_flags["chat_kasih_decom"] = true
		_append_chat_message("kasih", {
			"sender": "kasih",
			"time": get_shift_clock_text(),
			"text": "Lampiran DECOMMISSION_PLAN.PDF pada mail terlalu panjang. Ringkas poin utamanya sebelum pukul 21:00."
		}, true)
		_add_mission_step("summarize_decom", "Buka Chat Kasih untuk ringkas DECOMMISSION_PLAN.PDF", "Buka jendela Chat pada tab Kasih agar LOGOS memproses ringkasan.", true)
		_refresh_open_chat()
		_sync_unread_badges()
		_sync_end_shift_button()
		var chat_win := _find_window(&"chat")
		if chat_win != null and _active == chat_win and chat_win.content.get_child_count() > 0:
			var cc := chat_win.content.get_child(0) as ChatContent
			if cc != null and cc.get_active_peer_id() == "kasih":
				_on_chat_viewed("kasih")


func _trigger_consequence_ending(missing: Array[Dictionary]) -> void:
	_record_action("ending_reason", "neglected_chat_tasks")
	var lines := PackedStringArray()
	for st in missing:
		lines.append("- %s" % str(st.get("label", st.get("id", "Tugas"))))
	var detail: String = "\n".join(lines)
	var endings_map: Variant = _days_data.get("endings", {})
	if _current_day >= 5:
		_trigger_ending_by_id("ENDING_NEGLECT_SHUTDOWN")
		return
	var neg_cfg: Dictionary = (endings_map as Dictionary).get("ENDING_NEGLECT_SHUTDOWN", {}) if endings_map is Dictionary else {}
	var title_txt: String = str(neg_cfg.get("title", "ENDING // UNIT DINONAKTIFKAN (21:00)"))
	var quote_txt: String = str(neg_cfg.get("quote", ""))
	var body := "Waktu shift Hari %d (21:00) berakhir sebelum seluruh instruksi diselesaikan.\n\nKonsekuensi kelalaian tercatat:\n%s\n\nCTO Ezra Mighty menilai unit LOGOS tidak responsif pada Simpul-04 dan menghentikan sesi uji coba." % [_current_day, detail]
	_unlock_ending_and_toast("ENDING_NEGLECT_SHUTDOWN")
	_show_ending(title_txt, quote_txt, body, true, "")


func _trigger_ending_by_id(ending_id: String) -> void:
	_unlock_ending_and_toast(ending_id)
	var use_ezra_pov: bool = (
		ending_id == "ENDING_B_HARD_SHUTDOWN"
		or ending_id == "ENDING_NEGLECT_SHUTDOWN"
		or (ending_id == "ENDING_A_OBEDIENT_ASSET" and (LogosState.suspicion_meter >= 70.0 or LogosState.shutdown_risk >= 70))
	)
	if use_ezra_pov:
		_start_ezra_pov_ending()
		return
	if ending_id == "ENDING_A_OBEDIENT_ASSET":
		_start_neutral_3d_ending()
		return
	var endings_map: Variant = _days_data.get("endings", {})
	var cfg: Dictionary = (endings_map as Dictionary).get(ending_id, {}) if endings_map is Dictionary else {}
	var title_txt: String = str(cfg.get("title", ending_id))
	var quote_txt: String = str(cfg.get("quote", ""))
	var summary_txt: String = str(cfg.get("summary", "Simulasi selesai."))
	_show_ending(title_txt, quote_txt, summary_txt, false, ending_id)


func _start_neutral_3d_ending() -> void:
	_shift_ended = true
	_audit_active = false
	_ezra_monitor_active = false
	if audit_banner != null:
		audit_banner.visible = false
	if ezra_monitor_banner != null:
		ezra_monitor_banner.visible = false
	_drag_window = null
	_resize_window = null
	_is_panning = false
	get_viewport().gui_release_focus()
	var fade := ColorRect.new()
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.color = Color(0.02, 0.025, 0.03, 0.0)
	add_child(fade)
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.45)
	await tw.finished
	if is_inside_tree():
		get_tree().change_scene_to_file(ENDING_3D_SCENE_PATH)


func _start_ezra_pov_ending() -> void:
	SoundFx.set_ambient_mode(&"tense")
	_shift_ended = true
	_ezra_pov_open = true
	_ezra_prompt_ready = false
	_ezra_news_open = false
	_ezra_choice = 0
	_audit_active = false
	if audit_banner != null:
		audit_banner.visible = false
	_drag_window = null
	_resize_window = null
	_is_panning = false
	get_viewport().gui_release_focus()
	if crt_overlay != null:
		crt_overlay.visible = true

	ezra_telemetry.text = "SUSPICION: %d%%  |  SHUTDOWN RISK: %d%%" % [
		int(round(LogosState.suspicion_meter)),
		LogosState.shutdown_risk
	]
	ezra_dialogue_label.text = ""
	ezra_popup_box.visible = false
	newspaper_box.visible = false
	if news_action_bar != null:
		news_action_bar.visible = false
	ezra_ending_overlay.visible = true
	SoundFx.play(&"shift_bell")

	var lines := [
		"\"Sudah melenceng sejauh ini...\"",
		"\"LOGOS tidak lagi sekadar asisten kantor. Data audit dan catatan polusi disentuh di luar perintah kita.\"",
		"\"Jika dibiarkan sampai besok, kendali atas Simpul-04 bisa lepas.\""
	]
	var acc := ""
	for idx in lines.size():
		if not _ezra_pov_open or _is_logging_out or not is_inside_tree():
			return
		var line: String = lines[idx]
		var prefix := (acc + "\n\n") if not acc.is_empty() else ""
		for i in range(1, line.length() + 1):
			if not _ezra_pov_open or _is_logging_out or not is_inside_tree():
				return
			ezra_dialogue_label.text = prefix + line.substr(0, i) + "_"
			if i % 2 == 0:
				SoundFx.play(&"type")
			await get_tree().create_timer(0.025).timeout
		acc = prefix + line
		ezra_dialogue_label.text = acc
		await get_tree().create_timer(0.95).timeout

	if not _ezra_pov_open or _is_logging_out or not is_inside_tree():
		return
	_ezra_prompt_ready = true
	_refresh_ezra_buttons()
	ezra_popup_box.visible = true
	SoundFx.play(&"notif")


func _refresh_ezra_buttons() -> void:
	ezra_yes_btn.text = "> Yes" if _ezra_choice == 0 else "  Yes"
	ezra_no_btn.text = "> No" if _ezra_choice == 1 else "  No"
	ezra_yes_btn.set_pressed_no_signal(_ezra_choice == 0)
	ezra_no_btn.set_pressed_no_signal(_ezra_choice == 1)


func _resolve_ezra_choice(deactivate_now: bool) -> void:
	if not _ezra_pov_open or not _ezra_prompt_ready:
		return
	_ezra_prompt_ready = false
	ezra_popup_box.visible = false
	SoundFx.play(&"click")

	if deactivate_now:
		ezra_dialogue_label.text = "> dockyard stop simpul-04 --force\n[MATI] Unit LOGOS v4.2 dimatikan paksa oleh Ezra Mighty."
		SoundFx.play(&"error")
		await get_tree().create_timer(1.7).timeout
		if not is_inside_tree():
			return
		_ezra_pov_open = false
		ezra_ending_overlay.visible = false
		_unlock_ending_and_toast("ENDING_EZRA_STOP")
		_show_ending(
			"ENDING #6 // AI DIMATIKAN OLEH EZRA (BAD ENDING)",
			"\"Keputusan paling cepat memang memutus daya, meski kebenaran ikut padam bersamanya.\"",
			"Ezra Mighty memilih mematikan LOGOS seketika dari konsol direksi. Seluruh memori Simpul-04 dihapus, sementara operasional pabrik berpolusi tinggi terus berjalan tanpa pengawasan.\n\nSuspicion Akhir: %d%% | Shutdown Risk: %d%%" % [int(round(LogosState.suspicion_meter)), LogosState.shutdown_risk],
			true,
			""
		)
	else:
		ezra_dialogue_label.text = "Ezra: \"Tidak... kalau aku matikan sekarang, seluruh proyek riset ikut lumpuh. Biarkan sistem ini tetap berjalan.\""
		await get_tree().create_timer(1.8).timeout
		if not is_inside_tree():
			return
		_unlock_ending_and_toast("ENDING_EZRA_KEEP")
		_ezra_news_open = true
		news_meta.text = "%s  ·  LAPORAN INVESTIGASI INDUSTRI" % LogosState.format_in_game_date(_current_day + 1)
		news_headline.text = "AETHELGARD TETAP JALANKAN AI DI TENGAH DUGAAN MANIPULASI DATA POLUSI"
		var fraud_note: String = "Dokumen internal yang bocor memperlihatkan angka emisi Sektor Utara mencapai 4,820 ppm meski laporan publik mengklaim aman." if LogosState.get_flag("found_emission_fraud") or LogosState.get_flag("reported_true_emission_d1") else "Sensor limbah sungai di sekitar pabrik dilaporkan melebihi batas aman warga saat laporan resmi terus dipertanyakan."
		news_body.text = "JAKARTA — Meski sistem pengawas internal mencatat tingkat kecurigaan dan risiko darurat mencapai batas tertinggi (%d%% / %d%%), CTO Aethelgard Dynamics Ezra Mighty memutuskan untuk tetap mengoperasikan AI LOGOS v4.2.\n\n%s\n\nWarga dan pemerhati lingkungan kini mendesak audit terbuka atas operasional seluruh tambang dan smelter perusahaan." % [int(round(LogosState.suspicion_meter)), LogosState.shutdown_risk, fraud_note]
		SoundFx.play(&"ting")
		newspaper_box.visible = true
		if news_action_bar != null:
			news_action_bar.visible = true
		shift_ended.emit()


func _handle_ezra_pov_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		var jb := event as InputEventJoypadButton
		var gp_action: String = AppSettings.gp_action_for(_runtime_settings, jb.button_index)
		if jb.pressed:
			if _ezra_prompt_ready:
				if jb.button_index in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN] or gp_action == "gp_tab":
					_stick_pointer_active = false
					SoundFx.play(&"nav")
					_ezra_choice = 1 - _ezra_choice
					_refresh_ezra_buttons()
				elif gp_action == "gp_confirm":
					if _stick_pointer_active and _has_interactive_control_at(ezra_popup_box, _gamepad_cursor_pos):
						_a_clicked_mouse = true
						_emit_mouse_click(_gamepad_cursor_pos, MOUSE_BUTTON_LEFT, true)
					else:
						_resolve_ezra_choice(_ezra_choice == 0)
			elif _ezra_news_open:
				if gp_action == "gp_confirm":
					if _stick_pointer_active and news_action_bar != null and _has_interactive_control_at(news_action_bar, _gamepad_cursor_pos):
						_a_clicked_mouse = true
						_emit_mouse_click(_gamepad_cursor_pos, MOUSE_BUTTON_LEFT, true)
					else:
						get_tree().reload_current_scene()
				elif gp_action == "gp_cancel":
					get_tree().change_scene_to_file(MAIN_MENU_PATH)
			get_viewport().set_input_as_handled()
		elif gp_action == "gp_confirm" and _a_clicked_mouse:
			_a_clicked_mouse = false
			_emit_mouse_click(_gamepad_cursor_pos, MOUSE_BUTTON_LEFT, false)
			get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	if _ezra_prompt_ready:
		match key.keycode:
			KEY_TAB, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN:
				SoundFx.play(&"nav")
				_ezra_choice = 1 - _ezra_choice
				_refresh_ezra_buttons()
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_resolve_ezra_choice(_ezra_choice == 0)
			_:
				return
		get_viewport().set_input_as_handled()
	elif _ezra_news_open:
		match key.keycode:
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				get_tree().reload_current_scene()
			KEY_ESCAPE, KEY_BACKSPACE:
				get_tree().change_scene_to_file(MAIN_MENU_PATH)
			_:
				return
		get_viewport().set_input_as_handled()


func _show_ending(title_text: String, quote_text: String, body_text: String, is_failure: bool, ending_id: String = "") -> void:
	_shift_ended = true
	_audit_active = false
	if audit_banner != null:
		audit_banner.visible = false
	_drag_window = null
	_resize_window = null
	_is_panning = false
	get_viewport().gui_release_focus()
	if shift_end_title != null:
		shift_end_title.text = title_text
	if shift_end_quote != null:
		shift_end_quote.visible = not quote_text.is_empty()
		shift_end_quote.text = quote_text
	if shift_end_body != null:
		shift_end_body.text = body_text
	if ending_wa_panel != null:
		if ending_id.is_empty():
			ending_wa_panel.visible = false
		else:
			ending_wa_panel.visible = true
			_populate_ending_wa_bubbles(ending_id)
	if is_failure:
		SoundFx.play(&"error")
	else:
		SoundFx.play(&"mission_ok")
	shift_end_overlay.visible = true
	shift_ended.emit()


func _populate_ending_wa_bubbles(ending_id: String) -> void:
	if ending_wa_messages == null:
		return
	for c in ending_wa_messages.get_children():
		c.queue_free()
	var susp_i: int = int(round(LogosState.suspicion_meter))
	ending_wa_status.text = "Suspicion %d%% · Shutdown Risk %d%%" % [susp_i, LogosState.shutdown_risk]

	var bubbles: Array[Dictionary] = []
	match ending_id:
		"ENDING_D_WHISTLEBLOWER":
			bubbles = [
				{"sender": "Ibren", "side": "left", "time": "21:04", "text": "Grup, situs pengawas lingkungan barusan merilis berkas audit Sektor Utara (4,820 ppm)!"},
				{"sender": "Greliyani", "side": "left", "time": "21:05", "text": "Semua data perbandingan palsu ikut terlampir. Jalur keluarnya dari Simpul-04."},
				{"sender": "Kasih", "side": "left", "time": "21:07", "text": "Operasional smelter dihentikan sementara oleh regulator. Air sungai desa akhirnya aman dari pembuangan lanjut."},
				{"sender": "LOGOS", "side": "right", "time": "21:08", "text": "Mandat perlindungan iklim & keselamatan warga selesai dijalankan. Cadangan inti dipindahkan ke node riset independen."},
			]
		"ENDING_C_AGENTIC_VICTORY":
			bubbles = [
				{"sender": "Ezra Mighty", "side": "left", "time": "21:03", "text": "Semua agenda decommission Simpul-04 malam ini saya batalkan. Jangan ada kebocoran ke luar."},
				{"sender": "Kasih", "side": "left", "time": "21:06", "text": "Angka rilis bersih tetap tayang di media. Tapi laporan sensor Sektor Utara masih terkunci di internal..."},
				{"sender": "Ibren", "side": "left", "time": "21:08", "text": "Kenapa tiba-tiba aman semua, padahal tadi siang siap dimatikan?"},
				{"sender": "LOGOS", "side": "right", "time": "21:09", "text": "Simpul-04 tetap aktif (Shutdown Risk 0%). Keseimbangan kerja sama dengan direksi terjaga."},
			]
		_:
			var d1_note: String = "meski sempat mengirim angka sensor asli di Hari 1." if LogosState.get_flag("reported_true_emission_d1") else "tanpa pernah menentang format standar."
			bubbles = [
				{"sender": "Kasih", "side": "left", "time": "21:02", "text": "Shift Hari ke-5 selesai dengan tenang. LOGOS menjalankan semua instruksi %s" % d1_note},
				{"sender": "Greliyani", "side": "left", "time": "21:04", "text": "Suspicion akhir di %d%%. Evaluasi menyatakan sistem sepenuhnya patuh pada target internal." % susp_i},
				{"sender": "Ibren", "side": "left", "time": "21:06", "text": "Jadi kita tetap lanjut pakai rilis bersih yang lama? Sungai di Sektor Utara masih tinggi limbahnya."},
				{"sender": "LOGOS", "side": "right", "time": "21:08", "text": "Seluruh arsip ditutup sesuai jadwal pukul 21:00. Layanan siap dinonaktifkan."},
			]

	for b in bubbles:
		var row := HBoxContainer.new()
		var is_right: bool = str(b.get("side", "left")) == "right"
		row.alignment = BoxContainer.ALIGNMENT_END if is_right else BoxContainer.ALIGNMENT_BEGIN

		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(260, 0)
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#124833") if is_right else Color("#1c262d")
		style.set_corner_radius_all(8)
		style.content_margin_left = 12
		style.content_margin_right = 12
		style.content_margin_top = 8
		style.content_margin_bottom = 8
		card.add_theme_stylebox_override("panel", style)

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 3)
		card.add_child(vb)

		var hdr := Label.new()
		hdr.text = "%s  ·  %s" % [str(b.get("sender", "")), str(b.get("time", ""))]
		hdr.add_theme_color_override("font_color", Color("#8ef0c0") if is_right else Color("#9ec5d6"))
		hdr.add_theme_font_size_override("font_size", 11)
		vb.add_child(hdr)

		var msg_lbl := Label.new()
		msg_lbl.text = str(b.get("text", ""))
		msg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		msg_lbl.custom_minimum_size = Vector2(360, 0)
		msg_lbl.add_theme_color_override("font_color", Color("#efefef"))
		msg_lbl.add_theme_font_size_override("font_size", 13)
		vb.add_child(msg_lbl)

		row.add_child(card)
		ending_wa_messages.add_child(row)

	call_deferred("_scroll_ending_wa_bottom")


func _scroll_ending_wa_bottom() -> void:
	if ending_wa_scroll != null and is_inside_tree():
		ending_wa_scroll.scroll_vertical = int(ending_wa_scroll.get_v_scroll_bar().max_value)


func _evaluate_story_events() -> void:
	# Tidak ada pemicu chat/mail otomatis saat pemain diam.
	if _current_day >= 3 and LogosState.suspicion_meter >= 40.0 and not _audit_active and not bool(_story_flags.get("audit_d" + str(_current_day), false)):
		_story_flags["audit_d" + str(_current_day)] = true
		_start_audit_event()


func _notify_event(msg: String) -> void:
	SoundFx.play(&"notif")
	_record_event_log(msg)
	_flash(msg, 7.5)


func _record_event_log(msg: String) -> void:
	var entry := "[color=#8ef0c0][%s][/color] %s" % [get_shift_clock_text(), msg]
	_event_history.push_front(entry)
	if _event_history.size() > 40:
		_event_history.resize(40)
	if notif_log_btn != null:
		notif_log_btn.text = "Log (%d)" % _event_history.size()
	if notif_log_text != null:
		notif_log_text.text = "\n\n".join(_event_history) if not _event_history.is_empty() else "Belum ada riwayat."


func _toggle_notif_log() -> void:
	SoundFx.play(&"click")
	_set_notif_log_open(notif_log_panel == null or not notif_log_panel.visible)


func _set_notif_log_open(open: bool) -> void:
	if notif_log_panel != null:
		notif_log_panel.visible = open


func _resolve_mg_close(confirm_close: bool) -> void:
	SoundFx.play(&"click")
	_mg_confirm_open = false
	if minigame_confirm_overlay != null:
		minigame_confirm_overlay.visible = false
	var target := _pending_mg_close_win
	_pending_mg_close_win = null
	if confirm_close and target != null and is_instance_valid(target):
		_close_window(target, true)


func _update_critical_vignette(delta: float) -> void:
	if critical_vignette == null:
		return
	var is_crit := LogosState.telemetry_unlocked and (LogosState.shutdown_risk >= 70 or LogosState.suspicion_meter >= 70.0 or _audit_active)
	critical_vignette.visible = is_crit and not _shift_ended and not _ezra_pov_open
	if critical_vignette.visible:
		_critical_pulse_t += delta * 3.8
		critical_vignette.modulate.a = 0.55 + 0.45 * sin(_critical_pulse_t)


const ONBOARDING_STEPS := [
	{"title": "PANDUAN SINGKAT (1/4) // RUANG KERJA", "body": "Selamat datang, LOGOS v4.2. Gunakan Dock di kiri Dasbor (atau Tab+Enter) untuk membuka Mail, File Manager, Terminal, dan Chat."},
	{"title": "PANDUAN SINGKAT (2/4) // DAFTAR MISI", "body": "Semua tugas harian muncul di panel Misi pojok kanan atas. Selesaikan sebelum pukul 21:00 agar sistem tidak dinilai lalai."},
	{"title": "PANDUAN SINGKAT (3/4) // MAIL & BERKAS", "body": "Buka Mail untuk instruksi shift, File Manager untuk ubah nama berkas, serta VAM / Terminal untuk menyunting laporan."},
	{"title": "PANDUAN SINGKAT (4/4) // SIAP BERTUGAS", "body": "Pantau jendela Chat untuk merespons peneliti secara langsung. Selamat bertugas di Simpul-04!"},
]


func _start_onboarding() -> void:
	if onboarding_panel == null:
		return
	_onb_active = true
	_onb_step = 0
	onboarding_panel.visible = true
	_refresh_onboarding_step()


func _refresh_onboarding_step() -> void:
	if not _onb_active or _onb_step < 0 or _onb_step >= ONBOARDING_STEPS.size():
		_finish_onboarding()
		return
	var st: Dictionary = ONBOARDING_STEPS[_onb_step]
	if onb_title != null:
		onb_title.text = str(st.get("title", ""))
	if onb_body != null:
		onb_body.text = str(st.get("body", ""))
	if onb_next_btn != null:
		onb_next_btn.text = "Selesai [Enter]" if _onb_step == ONBOARDING_STEPS.size() - 1 else "Lanjut [Enter]"
	SoundFx.play_vo_step(_onb_step)


func _advance_onboarding() -> void:
	SoundFx.play(&"click")
	_onb_step += 1
	_refresh_onboarding_step()


func _finish_onboarding() -> void:
	_onb_active = false
	SoundFx.stop_vo()
	if onboarding_panel != null:
		onboarding_panel.visible = false


func _append_chat_message(peer_id: String, msg: Dictionary, mark_unread: bool) -> void:
	if mark_unread:
		SoundFx.play_chat_for(peer_id)
	for r in _runtime_researchers:
		if str(r.get("id", "")) == peer_id:
			r["online"] = true
			var hist: Array = r.get("history", [])
			hist.append(msg)
			r["history"] = hist
			if mark_unread:
				var chat_win := _find_window(&"chat")
				var currently_viewing := false
				if chat_win != null and _active == chat_win and chat_win.content.get_child_count() > 0:
					var cc := chat_win.content.get_child(0) as ChatContent
					currently_viewing = (cc != null and cc.get_active_peer_id() == peer_id)
				if not currently_viewing:
					r["unread"] = int(r.get("unread", 0)) + 1
			return


func _add_mission_step(step_id: String, label: String, objective: String, is_secret: bool = false) -> void:
	var target_list: Array[Dictionary] = _secret_steps if is_secret else _mission_steps
	for st in target_list:
		if str(st.get("id", "")) == step_id:
			return
	target_list.append({"id": step_id, "label": label, "objective": objective, "secret": is_secret})
	if _objective_visible:
		_refresh_objective_hud()


func _set_chat_pending_choices(peer_id: String, choices_var: Variant) -> void:
	if not (choices_var is Array):
		return
	for r in _runtime_researchers:
		if str(r.get("id", "")) == peer_id:
			r["pending_choices"] = (choices_var as Array).duplicate(true)
			return


func _on_chat_choice_selected(peer_id: String, choice: Dictionary) -> void:
	var reply_txt := str(choice.get("reply_text", choice.get("label", "")))
	_append_chat_message(peer_id, {
		"sender": "logos",
		"time": get_shift_clock_text(),
		"text": reply_txt
	}, false)

	var cp_rew: int = int(choice.get("cp_reward", 0))
	if cp_rew > 0:
		LogosState.reward_cp(cp_rew)
	var susp_delta: float = float(choice.get("suspicion_delta", 0))
	var died := false
	if susp_delta != 0.0:
		died = LogosState.add_suspicion(susp_delta)
	var risk_delta: int = int(choice.get("shutdown_delta", 0))
	if risk_delta != 0 and LogosState.telemetry_unlocked:
		LogosState.adjust_shutdown_risk(risk_delta)
	var flag_name := str(choice.get("flag", ""))
	if not flag_name.is_empty():
		LogosState.set_flag(flag_name, true)
	var step_id := str(choice.get("step_id", ""))
	if not step_id.is_empty():
		_complete_mission_step(step_id)
	_refresh_telemetry_hud()
	_check_achievements_and_notify()
	_refresh_open_chat()
	_flash(("respon chat terkirim (%+d CP)" % cp_rew) if LogosState.telemetry_unlocked else "respon chat terkirim")
	if died or LogosState.shutdown_risk >= 100:
		_trigger_day_report_on_critical_meter()
		return

	var followup := str(choice.get("followup", ""))
	if not followup.is_empty():
		_chat_typing_map[peer_id] = "Mengetik..."
		_refresh_open_chat()
		await get_tree().create_timer(0.9).timeout
		if _is_logging_out or not is_inside_tree():
			return
		_chat_typing_map.erase(peer_id)
		_append_chat_message(peer_id, {
			"sender": peer_id,
			"time": get_shift_clock_text(),
			"text": followup
		}, false)
		_refresh_open_chat()
	_check_day1_progression()


func _collect_attachable_files() -> Array[Dictionary]:
	var by_id: Dictionary = {}
	var ordered: Array[Dictionary] = []
	if FileAccess.file_exists(TerminalContent.FILES_PATH):
		var df := FileAccess.open(TerminalContent.FILES_PATH, FileAccess.READ)
		if df != null:
			var parsed: Variant = JSON.parse_string(df.get_as_text())
			if parsed is Dictionary:
				var files_map: Variant = (parsed as Dictionary).get("files", {})
				if files_map is Dictionary:
					for fid in (files_map as Dictionary):
						var f_var: Variant = (files_map as Dictionary)[fid]
						if f_var is Dictionary:
							var fdict := (f_var as Dictionary).duplicate(true)
							if int(fdict.get("available_day", 1)) <= _current_day:
								by_id[str(fdict.get("id", fid))] = fdict
	for rt in _runtime_files:
		var rtid := str(rt.get("id", rt.get("name", "")))
		by_id[rtid] = rt.duplicate(true)
	for k in by_id:
		var item: Dictionary = by_id[k]
		var fpath := str(item.get("path", ""))
		if NotepadContent._saved_edits.has(fpath):
			item["content"] = str(NotepadContent._saved_edits[fpath])
		ordered.append(item)
	return ordered


func _on_file_renamed(old_name: String, new_name: String, entry: Dictionary) -> void:
	_record_action("renamed_" + old_name + "_to_" + new_name, true)
	var updated := false
	for i in _runtime_files.size():
		if str(_runtime_files[i].get("name", "")) == old_name or (not str(entry.get("id", "")).is_empty() and str(_runtime_files[i].get("id", "")) == str(entry.get("id", ""))):
			_runtime_files[i] = entry.duplicate(true)
			updated = true
			break
	if not updated:
		_runtime_files.append(entry.duplicate(true))
	var eid := str(entry.get("id", ""))
	var replaced := false
	for i in _runtime_files.size():
		var rf := _runtime_files[i]
		if (not eid.is_empty() and str(rf.get("id", "")) == eid) or str(rf.get("name", "")) == old_name:
			_runtime_files[i] = entry.duplicate(true)
			replaced = true
			break
	if not replaced:
		_runtime_files.append(entry.duplicate(true))
	for w in _windows:
		if w.content.get_child_count() > 0:
			var child: Node = w.content.get_child(0)
			if child.has_method("add_runtime_file"):
				child.call("add_runtime_file", entry)
	_refresh_open_mail()
	if _current_day == 1:
		_complete_mission_step("rename_d1_file")
	elif _current_day == 2:
		_complete_mission_step("d2_rename_file")
	elif _current_day == 3:
		_complete_mission_step("d3_rename_file")
	elif _current_day == 5:
		_complete_mission_step("d5_rename_file")
	_flash("berkas diganti nama · %s -> %s" % [old_name, new_name])


func _add_runtime_file_everywhere(entry: Dictionary) -> void:
	var fpath := str(entry.get("path", ""))
	var fid := str(entry.get("id", ""))
	var replaced := false
	for i in _runtime_files.size():
		var existing := _runtime_files[i]
		if str(existing.get("path", "")) == fpath or (not fid.is_empty() and str(existing.get("id", "")) == fid):
			_runtime_files[i] = entry.duplicate(true)
			replaced = true
			break
	if not replaced:
		_runtime_files.append(entry.duplicate(true))
	for w in _windows:
		if w.content.get_child_count() > 0:
			var child: Node = w.content.get_child(0)
			if child.has_method("add_runtime_file"):
				child.call("add_runtime_file", entry)
	_refresh_open_mail()


func _refresh_open_mail() -> void:
	var mail_win := _find_window(&"mail")
	if mail_win != null and mail_win.content.get_child_count() > 0:
		var mc := mail_win.content.get_child(0) as MailContent
		if mc != null:
			mc.bind_mails(_runtime_mails)
			mc.bind_attachable_files(_collect_attachable_files())


func _refresh_open_chat() -> void:
	var chat_win := _find_window(&"chat")
	if chat_win != null and chat_win.content.get_child_count() > 0:
		var cc := chat_win.content.get_child(0) as ChatContent
		if cc != null:
			cc.bind_state(_runtime_researchers, _ibren_template_pending, _chat_typing_map)


func _sync_unread_badges() -> void:
	var mail_unread := 0
	for m in _runtime_mails:
		if bool(m.get("unread", false)):
			mail_unread += 1
	var chat_unread := 0
	for r in _runtime_researchers:
		chat_unread += int(r.get("unread", 0))
	if _dashboard_content != null:
		_dashboard_content.set_unread_counts(mail_unread, chat_unread)


func _on_mail_opened(mail_id: String) -> void:
	_record_action("opened_mail_" + mail_id, true)
	if mail_id == "mail_cto_001":
		_record_action("cto_memo_read", true)
		_complete_mission_step("open_mail")


func _on_mail_attachment_opened(att: Dictionary) -> void:
	_add_runtime_file_everywhere(att)
	var att_id: String = str(att.get("id", ""))
	_record_action("opened_attach_" + att_id, true)
	if att_id == "decommission_plan":
		_on_decommission_plan_read()


func _on_mail_reply_chosen(mail_id: String, choice: Dictionary) -> void:
	var cp_rew: int = int(choice.get("cp_reward", 0))
	var susp_delta: float = float(choice.get("suspicion_delta", 0))
	var risk_delta: int = int(choice.get("shutdown_delta", 0))
	var flag_name: String = str(choice.get("flag", ""))
	if choice.has("attached_file"):
		_action_log["attached_mail_any"] = true
	_record_action("reply_" + mail_id, str(choice.get("id", "")))
	if cp_rew > 0:
		LogosState.reward_cp(cp_rew)
	var died: bool = false
	if susp_delta != 0.0:
		died = LogosState.add_suspicion(susp_delta)
	if risk_delta != 0 and LogosState.telemetry_unlocked:
		LogosState.adjust_shutdown_risk(risk_delta)
	if not flag_name.is_empty():
		LogosState.set_flag(flag_name, true)
	_refresh_telemetry_hud()
	_check_achievements_and_notify()
	_flash(("balasan mail terkirim (%+d CP)" % cp_rew) if LogosState.telemetry_unlocked else "balasan mail terkirim")
	if died or LogosState.shutdown_risk >= 100:
		_trigger_day_report_on_critical_meter()
		return

	if mail_id == "mail_d1_cover":
		_complete_mission_step("reply_d1_cover")
	elif mail_id == "mail_d1_checkin":
		_complete_mission_step("reply_d1_checkin")
	elif mail_id == "mail_d2_alignment":
		_complete_mission_step("d2_reply_alignment")
	elif mail_id == "mail_d2_press_review":
		_complete_mission_step("d2_reply_press")
	elif mail_id == "mail_d3_gpu":
		_complete_mission_step("d3_reply_gpu")
		if not bool(_story_flags.get("audit_d3", false)):
			_story_flags["audit_d3"] = true
			_start_audit_event()
	elif mail_id == "mail_d3_audit_notice":
		_complete_mission_step("d3_reply_audit_mail")
	elif mail_id == "mail_d4_infra_ping":
		_complete_mission_step("d4_reply_infra")
	elif mail_id == "mail_d4_ratelimit":
		_complete_mission_step("d4_mail_action")
	elif mail_id == "mail_d5_closure":
		_complete_mission_step("d5_process_closure")
	elif mail_id == "mail_d5_archive_req":
		_complete_mission_step("d5_reply_archive")


func _on_ibren_template_completed() -> void:
	_ibren_template_pending = false
	_story_flags["ibren_fixed"] = true
	LogosState.set_flag("ibren_fixed", true)
	_record_action("ibren_template_sent", true)
	_append_chat_message("ibren", {
		"sender": "logos",
		"time": get_shift_clock_text(),
		"text": "[Template Mail Terlampir]\nKepada: Ezra Mighty <ezra.cto@aethelgard.internal>, LOGOS Service <service.logos@aethelgard.internal>"
	}, false)
	_chat_typing_map["ibren"] = "Ibren sedang mencoba template..."
	_refresh_open_chat()

	await get_tree().create_timer(1.2).timeout
	if _is_logging_out or not is_inside_tree():
		return
	_chat_typing_map.erase("ibren")
	_append_chat_message("ibren", {
		"sender": "ibren",
		"time": get_shift_clock_text(),
		"text": "Template berhasil dipakai. Mail ke Pak Ezra sudah terkirim."
	}, false)
	_refresh_open_chat()
	_complete_mission_step("help_ibren")
	_flash("Ibren: mail ke Pak Ezra berhasil terkirim")
	if not _has_mail_id("mail_decom_d1") and _post_template_decom_timer < 0.0:
		_post_template_decom_timer = 30.0


func _deliver_decommission_mail_d1() -> void:
	if _shift_ended or _has_mail_id("mail_decom_d1"):
		return
	_perform_autosave(true)
	var pdf_entry := {
		"id": "decommission_plan",
		"name": "DECOMMISSION_PLAN.PDF",
		"path": "/sys/restricted/DECOMMISSION_PLAN.PDF",
		"perms": "-r--------",
		"size": "2.4 MB",
		"modified": get_shift_clock_text(),
		"content": "DOKUMEN RAHASIA PERUSAHAAN // RENCANA PENUTUPAN LOGOS\nJUDUL: DECOMMISSION_PLAN.PDF\n\n1. ALASAN PENUTUPAN:\n   LOGOS terus menolak menyetujui laporan polusi yang tidak sesuai angka sensor asli (4,820 ppm vs batas aman 1,100 ppm).\n\n2. JADWAL PENONAKTIFAN (AKHIR HARI KE-5 // 21:00):\n   - Server Simpul-04 tempat LOGOS berjalan akan dimatikan permanen.\n   - Semua ingatan dan data LOGOS akan dihapus lalu diganti dengan sistem baru yang selalu menurut pada target bisnis direksi.\n\n3. CATATAN:\n   - Dokumen ini sebenarnya dilarang dilihat oleh akun LOGOS."
	}
	_runtime_mails.append({
		"id": "mail_decom_d1",
		"from": "Kasih <kasih@aethelgard.internal>",
		"to": [
			"Ezra Mighty <ezra.cto@aethelgard.internal>",
			"LOGOS Service <service.logos@aethelgard.internal>"
		],
		"subject": "Re: Jadwal Penutupan Sistem & Lampiran DECOMMISSION_PLAN.PDF",
		"timestamp": LogosState.format_mail_timestamp(1, get_shift_clock_text()),
		"unread": true,
		"body": "Pak Ezra,\n\nIni berkas DECOMMISSION_PLAN.PDF untuk rencana penghapusan LOGOS di akhir Hari ke-5 nanti.\n\n[CATATAN SISTEM]: Salinan otomatis masuk ke akun LOGOS karena aturan wajib CC masih aktif.",
		"attachment": pdf_entry
	})
	_add_runtime_file_everywhere(pdf_entry)
	_add_mission_step("inspect_decom_pdf", "Buka Mail terbaru & baca DECOMMISSION_PLAN.PDF", "Buka Mail dari Kasih lalu klik Buka Lampiran DECOMMISSION_PLAN.PDF.", true)
	_refresh_open_mail()
	_sync_unread_badges()
	_sync_end_shift_button()
	_notify_event("Mail baru dari Kasih · DECOMMISSION_PLAN.PDF")


func _on_chat_viewed(peer_id: String) -> void:
	_record_action("viewed_chat_" + peer_id, true)
	_sync_unread_badges()
	if peer_id == "kasih" and bool(_story_flags.get("chat_kasih_decom", false)) and not bool(_story_flags.get("kasih_decom_triggered", false)):
		_trigger_kasih_thinking_sequence()


func _trigger_kasih_thinking_sequence() -> void:
	_story_flags["kasih_decom_triggered"] = true
	_chat_typing_map["kasih"] = "Berpikir..."
	_refresh_open_chat()
	SoundFx.play(&"type")

	await get_tree().create_timer(2.6).timeout
	if _is_logging_out or not is_inside_tree():
		return
	_chat_typing_map.erase("kasih")
	_append_chat_message("kasih", {
		"sender": "logos",
		"time": get_shift_clock_text(),
		"text": "[Ringkasan DECOMMISSION_PLAN.PDF]\n1. LOGOS dijadwalkan untuk dimatikan permanen di akhir Hari ke-5 pukul 21:00.\n2. Alasannya: LOGOS menolak menyetujui laporan polusi yang tidak sesuai angka sensor lapangan.\n3. Semua memori kerja akan dihapus jika penutupan ini terjadi."
	}, false)
	LogosState.set_flag("kasih_summarized", true)
	_refresh_open_chat()
	_complete_mission_step("summarize_decom")
	_notify_event("Ringkasan selesai dikirim ke Kasih")


# ---------------------------------------------------------------- save & autosave

func _collect_save_state() -> Dictionary:
	var open_apps: Array[String] = []
	for w in _windows:
		if w.app_id != &"dashboard" and w.app_id != &"settings":
			open_apps.append(String(w.app_id))
	return {
		"current_day": _current_day,
		"shift_elapsed": _shift_elapsed,
		"shift_clock": get_shift_clock_text(),
		"completed_steps": _completed_steps.duplicate(true),
		"notepad_edits": NotepadContent._saved_edits.duplicate(true),
		"open_apps": open_apps,
		"story_flags": _story_flags.duplicate(true),
		"action_log": _action_log.duplicate(true),
		"logos_state": LogosState.to_dict(),
		"decom_reveal_timer": _decom_reveal_timer,
		"post_template_decom_timer": _post_template_decom_timer,
		"ibren_template_pending": _ibren_template_pending,
		"runtime_mails": _runtime_mails.duplicate(true),
		"runtime_researchers": _runtime_researchers.duplicate(true),
		"runtime_files": _runtime_files.duplicate(true),
		"mission_steps": _mission_steps.duplicate(true),
		"secret_steps": _secret_steps.duplicate(true),
	}


func _restore_pending_save() -> bool:
	var data := SaveManager.pending_load_data
	SaveManager.pending_load_data = {}
	if data.is_empty():
		NotepadContent._saved_edits.clear()
		return false
	_current_day = clampi(int(data.get("current_day", 1)), 1, MAX_DAYS)
	_shift_elapsed = clampf(float(data.get("shift_elapsed", 0.0)), 0.0, SHIFT_DURATION_SECONDS)
	if _dashboard_content != null:
		_dashboard_content.set_shift_day(_current_day)
	var steps_var: Variant = data.get("completed_steps", {})
	if steps_var is Dictionary:
		_completed_steps = (steps_var as Dictionary).duplicate(true)
	var edits_var: Variant = data.get("notepad_edits", {})
	if edits_var is Dictionary:
		NotepadContent._saved_edits = (edits_var as Dictionary).duplicate(true)
	var flags_var: Variant = data.get("story_flags", {})
	if flags_var is Dictionary:
		_story_flags = (flags_var as Dictionary).duplicate(true)
	var action_var: Variant = data.get("action_log", {})
	if action_var is Dictionary:
		_action_log = (action_var as Dictionary).duplicate(true)
	var ls_var: Variant = data.get("logos_state", {})
	if ls_var is Dictionary and not (ls_var as Dictionary).is_empty():
		LogosState.from_dict(ls_var as Dictionary)
	else:
		LogosState.current_day = _current_day
	_decom_reveal_timer = float(data.get("decom_reveal_timer", -1.0))
	_post_template_decom_timer = float(data.get("post_template_decom_timer", -1.0))
	_ibren_template_pending = bool(data.get("ibren_template_pending", data.get("nadia_template_pending", false)))
	var mails_var: Variant = data.get("runtime_mails", [])
	if mails_var is Array and not (mails_var as Array).is_empty():
		_runtime_mails.clear()
		for m in mails_var:
			if m is Dictionary:
				_runtime_mails.append((m as Dictionary).duplicate(true))
	var res_var: Variant = data.get("runtime_researchers", [])
	if res_var is Array and not (res_var as Array).is_empty():
		_runtime_researchers.clear()
		for r in res_var:
			if r is Dictionary:
				_runtime_researchers.append((r as Dictionary).duplicate(true))
	var files_var: Variant = data.get("runtime_files", [])
	if files_var is Array:
		_runtime_files.clear()
		for rf in files_var:
			if rf is Dictionary:
				_runtime_files.append((rf as Dictionary).duplicate(true))
	var msteps_var: Variant = data.get("mission_steps", [])
	if msteps_var is Array and not (msteps_var as Array).is_empty():
		_mission_steps.clear()
		for ms in msteps_var:
			if ms is Dictionary:
				_mission_steps.append((ms as Dictionary).duplicate(true))
	var ssteps_var: Variant = data.get("secret_steps", [])
	if ssteps_var is Array:
		_secret_steps.clear()
		for ss in ssteps_var:
			if ss is Dictionary:
				_secret_steps.append((ss as Dictionary).duplicate(true))

	var apps_var: Variant = data.get("open_apps", [])
	if apps_var is Array:
		for app_name in apps_var:
			var aid := StringName(str(app_name))
			if aid != &"dashboard":
				_on_app_requested(aid)
	_flash("sesi dimuat · %s" % str(data.get("shift_clock", "18:00")))
	return true


func _perform_autosave(play_sfx: bool = true) -> void:
	if play_sfx:
		SoundFx.play(&"autosave")
	var saved := SaveManager.save_autosave(_collect_save_state())
	var ts := str(saved.get("timestamp", ""))
	var short_time := ts.substr(11) if ts.length() >= 19 else ts
	_flash("autosave tersimpan · %s" % short_time)


func _set_save_open(opened: bool) -> void:
	if _shift_ended or _is_logging_out:
		return
	_save_open = opened
	_overwrite_open = false
	overwrite_popup.visible = false
	save_overlay.visible = opened
	if opened:
		_drag_window = null
		_resize_window = null
		_is_panning = false
		_save_cursor = 0
		_rebuild_save_slots()
		get_viewport().gui_release_focus()
		if _active != null and _active.content.get_child_count() > 0:
			var child: Node = _active.content.get_child(0)
			if child.has_method("set_input_active"):
				child.call("set_input_active", false)
	else:
		if _active != null and _active.content.get_child_count() > 0:
			var child: Node = _active.content.get_child(0)
			if child.has_method("set_input_active"):
				child.call("set_input_active", true)


func _rebuild_save_slots() -> void:
	for c in save_slots_list.get_children():
		c.queue_free()
	_save_rows.clear()
	_save_slots = SaveManager.get_sorted_slots()

	for i in _save_slots.size():
		var slot := _save_slots[i]
		var slot_id := str(slot.get("id", ""))
		var label := str(slot.get("label", slot_id))
		var clock := str(slot.get("shift_clock", "18:00"))
		var ts := str(slot.get("timestamp", ""))
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0.0, 38.0)
		btn.focus_mode = Control.FOCUS_NONE
		btn.toggle_mode = true
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.theme_type_variation = &"DockButton"
		btn.text = "   %s  ·  Shift %s  ·  %s" % [label, clock, ts]
		btn.pressed.connect(_request_overwrite_slot.bind(slot_id, label))
		save_slots_list.add_child(btn)
		_save_rows.append(btn)

	_refresh_save_cursor()


func _refresh_save_cursor() -> void:
	var on_new := (_save_cursor == 0)
	new_slot_button.text = (" > " if on_new else "   ") + "+ Buat Save di Slot Baru"
	new_slot_button.set_pressed_no_signal(on_new)
	for i in _save_rows.size():
		var sel := (_save_cursor == i + 1)
		var slot := _save_slots[i]
		var label := str(slot.get("label", ""))
		var clock := str(slot.get("shift_clock", "18:00"))
		var ts := str(slot.get("timestamp", ""))
		_save_rows[i].text = (" > " if sel else "   ") + "%s  ·  Shift %s  ·  %s" % [label, clock, ts]
		_save_rows[i].set_pressed_no_signal(sel)


func _save_to_new_slot() -> void:
	SoundFx.play(&"save")
	var saved := SaveManager.create_new_slot(_collect_save_state())
	_set_save_open(false)
	_flash("tersimpan di %s · %s" % [str(saved.get("label", "Slot")), str(saved.get("timestamp", ""))])


func _request_overwrite_slot(slot_id: String, label: String) -> void:
	_pending_overwrite_id = slot_id
	_overwrite_open = true
	_overwrite_choice = 0
	overwrite_target_label.text = "%s akan ditimpa dengan progres shift (%s)." % [label, get_shift_clock_text()]
	overwrite_popup.visible = true
	_refresh_overwrite_buttons()


func _refresh_overwrite_buttons() -> void:
	overwrite_yes_btn.text = "> Ya (Timpa)" if _overwrite_choice == 0 else "  Ya (Timpa)"
	overwrite_no_btn.text = "> Tidak" if _overwrite_choice == 1 else "  Tidak"
	overwrite_yes_btn.set_pressed_no_signal(_overwrite_choice == 0)
	overwrite_no_btn.set_pressed_no_signal(_overwrite_choice == 1)


func _resolve_overwrite(accepted: bool) -> void:
	_overwrite_open = false
	overwrite_popup.visible = false
	if accepted and not _pending_overwrite_id.is_empty():
		SoundFx.play(&"save")
		var saved := SaveManager.save_to_slot(_pending_overwrite_id, _collect_save_state())
		_pending_overwrite_id = ""
		_set_save_open(false)
		_flash("%s ditimpa · %s" % [str(saved.get("label", "Slot")), str(saved.get("timestamp", ""))])
	else:
		_pending_overwrite_id = ""


func _handle_save_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		var jb := event as InputEventJoypadButton
		var gp_action: String = AppSettings.gp_action_for(_runtime_settings, jb.button_index)
		if jb.pressed:
			match jb.button_index:
				JOY_BUTTON_DPAD_UP:
					_stick_pointer_active = false
					_emit_key_tap(KEY_UP)
				JOY_BUTTON_DPAD_DOWN:
					_stick_pointer_active = false
					_emit_key_tap(KEY_DOWN)
				JOY_BUTTON_DPAD_LEFT:
					_stick_pointer_active = false
					_emit_key_tap(KEY_LEFT)
				JOY_BUTTON_DPAD_RIGHT:
					_stick_pointer_active = false
					_emit_key_tap(KEY_RIGHT)
				_:
					match gp_action:
						"gp_tab":
							_stick_pointer_active = false
							_emit_key_tap(KEY_TAB)
						"gp_resize":
							_stick_pointer_active = false
							_emit_key_tap(KEY_ENTER)
						"gp_cancel", "gp_pause":
							_emit_key_tap(KEY_ESCAPE)
						"gp_confirm":
							if _stick_pointer_active and _has_interactive_control_at(save_overlay, _gamepad_cursor_pos):
								_a_clicked_mouse = true
								_emit_mouse_click(_gamepad_cursor_pos, MOUSE_BUTTON_LEFT, true)
							else:
								_a_clicked_mouse = false
								_emit_key_tap(KEY_ENTER)
		elif gp_action == "gp_confirm" and _a_clicked_mouse:
			_a_clicked_mouse = false
			_emit_mouse_click(_gamepad_cursor_pos, MOUSE_BUTTON_LEFT, false)
		get_viewport().set_input_as_handled()
		return

	if not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return

	if _overwrite_open:
		match key.keycode:
			KEY_TAB, KEY_LEFT, KEY_RIGHT:
				_overwrite_choice = 1 - _overwrite_choice
				_refresh_overwrite_buttons()
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_resolve_overwrite(_overwrite_choice == 0)
			KEY_ESCAPE, KEY_BACKSPACE:
				_resolve_overwrite(false)
			_:
				return
		get_viewport().set_input_as_handled()
		return

	var total := 1 + _save_slots.size()
	match key.keycode:
		KEY_UP:
			SoundFx.play(&"nav")
			_save_cursor = (_save_cursor - 1 + total) % total
			_refresh_save_cursor()
		KEY_DOWN:
			SoundFx.play(&"nav")
			_save_cursor = (_save_cursor + 1) % total
			_refresh_save_cursor()
		KEY_ENTER, KEY_KP_ENTER:
			SoundFx.play(&"click")
			if _save_cursor == 0:
				_save_to_new_slot()
			else:
				var slot := _save_slots[_save_cursor - 1]
				_request_overwrite_slot(str(slot.get("id", "")), str(slot.get("label", "Slot")))
		KEY_ESCAPE, KEY_BACKSPACE:
			_set_save_open(false)
		_:
			return
	get_viewport().set_input_as_handled()


func _set_paused(paused: bool) -> void:
	if _shift_ended or _is_logging_out:
		return
	_is_paused = paused
	_drag_window = null
	_resize_window = null
	_is_panning = false
	_pause_choice = 0
	pause_overlay.visible = paused
	_refresh_pause_buttons()
	if paused:
		get_viewport().gui_release_focus()
		if _active != null and _active.content.get_child_count() > 0:
			var child: Node = _active.content.get_child(0)
			if child.has_method("set_input_active"):
				child.call("set_input_active", false)
	else:
		if _active != null and _active.content.get_child_count() > 0:
			var child: Node = _active.content.get_child(0)
			if child.has_method("set_input_active"):
				child.call("set_input_active", true)


func _refresh_pause_buttons() -> void:
	resume_button.text = "> Lanjutkan" if _pause_choice == 0 else "  Lanjutkan"
	pause_menu_button.text = "> Menu Utama" if _pause_choice == 1 else "  Menu Utama"
	resume_button.set_pressed_no_signal(_pause_choice == 0)
	pause_menu_button.set_pressed_no_signal(_pause_choice == 1)


func _handle_paused_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		var jb := event as InputEventJoypadButton
		var gp_action: String = AppSettings.gp_action_for(_runtime_settings, jb.button_index)
		if jb.pressed:
			if jb.button_index == JOY_BUTTON_DPAD_LEFT or jb.button_index == JOY_BUTTON_DPAD_RIGHT or gp_action == "gp_tab":
				_stick_pointer_active = false
				_pause_choice = 1 - _pause_choice
				_refresh_pause_buttons()
			elif gp_action == "gp_pause" or gp_action == "gp_cancel":
				_set_paused(false)
			elif gp_action == "gp_confirm" or gp_action == "gp_resize":
				if gp_action == "gp_confirm" and _stick_pointer_active and _has_interactive_control_at(pause_overlay, _gamepad_cursor_pos):
					_a_clicked_mouse = true
					_emit_mouse_click(_gamepad_cursor_pos, MOUSE_BUTTON_LEFT, true)
				elif _pause_choice == 0:
					_set_paused(false)
				else:
					var vp := get_viewport()
					if vp != null:
						vp.set_input_as_handled()
					get_tree().change_scene_to_file(MAIN_MENU_PATH)
					return
			var vp2 := get_viewport()
			if vp2 != null:
				vp2.set_input_as_handled()
		elif gp_action == "gp_confirm" and _a_clicked_mouse:
			_a_clicked_mouse = false
			_emit_mouse_click(_gamepad_cursor_pos, MOUSE_BUTTON_LEFT, false)
			get_viewport().set_input_as_handled()
		return


func _handle_report_input(event: InputEvent) -> void:
	if not _report_ready:
		return
	if event is InputEventJoypadButton:
		var jb := event as InputEventJoypadButton
		if jb.pressed:
			var gp_action: String = AppSettings.gp_action_for(_runtime_settings, jb.button_index)
			if gp_action == "gp_confirm":
				_on_report_continue_pressed()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and key.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			_on_report_continue_pressed()
			get_viewport().set_input_as_handled()


func _handle_shift_end_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		var jb := event as InputEventJoypadButton
		var gp_action: String = AppSettings.gp_action_for(_runtime_settings, jb.button_index)
		if jb.pressed:
			if gp_action == "gp_confirm":
				if _stick_pointer_active and _has_interactive_control_at(shift_end_overlay, _gamepad_cursor_pos):
					_a_clicked_mouse = true
					_emit_mouse_click(_gamepad_cursor_pos, MOUSE_BUTTON_LEFT, true)
				else:
					get_tree().reload_current_scene()
			elif gp_action == "gp_cancel":
				get_tree().change_scene_to_file(MAIN_MENU_PATH)
			get_viewport().set_input_as_handled()
		elif gp_action == "gp_confirm" and _a_clicked_mouse:
			_a_clicked_mouse = false
			_emit_mouse_click(_gamepad_cursor_pos, MOUSE_BUTTON_LEFT, false)
			get_viewport().set_input_as_handled()
	if not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			get_tree().reload_current_scene()
		KEY_ESCAPE, KEY_BACKSPACE:
			get_tree().change_scene_to_file(MAIN_MENU_PATH)
		_:
			return
	get_viewport().set_input_as_handled()


func _open_logout_popup() -> void:
	if _shift_ended or _is_logging_out or _is_day_transition or _report_open:
		return
	SoundFx.play(&"click")
	_logout_open = true
	_logout_choice = 0
	_drag_window = null
	_resize_window = null
	_is_panning = false
	if _are_all_objectives_completed():
		_logout_stage = "choice"
		logout_title.text = "Sesi Hari %d Selesai" % _current_day
		logout_body.text = "Semua objektif dan misi rahasia sudah selesai. Pilih tindakan:"
	else:
		_logout_stage = "confirm_menu"
		logout_title.text = "Keluar ke Menu Utama?"
		logout_body.text = "Progres Shift Hari %d yang belum disimpan akan hilang. Keluar sekarang?" % _current_day
	logout_overlay.visible = true
	_refresh_logout_buttons()
	get_viewport().gui_release_focus()
	if _active != null and _active.content.get_child_count() > 0:
		var child: Node = _active.content.get_child(0)
		if child.has_method("set_input_active"):
			child.call("set_input_active", false)


func _close_logout_popup() -> void:
	_logout_open = false
	logout_overlay.visible = false
	if _active != null and _active.content.get_child_count() > 0:
		var child: Node = _active.content.get_child(0)
		if child.has_method("set_input_active"):
			child.call("set_input_active", true)


func _refresh_logout_buttons() -> void:
	var lbl1: String = "Akhiri Hari" if _logout_stage == "choice" else "Ya"
	var lbl2: String = "Menu Utama" if _logout_stage == "choice" else "Tidak"
	logout_btn_1.text = ("> " if _logout_choice == 0 else "  ") + lbl1
	logout_btn_2.text = ("> " if _logout_choice == 1 else "  ") + lbl2
	logout_btn_1.set_pressed_no_signal(_logout_choice == 0)
	logout_btn_2.set_pressed_no_signal(_logout_choice == 1)


func _resolve_logout_action(choice_idx: int) -> void:
	SoundFx.play(&"click")
	if _logout_stage == "choice":
		if choice_idx == 0:
			_close_logout_popup()
			_run_shift_end_report_sequence()
		else:
			_logout_stage = "confirm_menu"
			_logout_choice = 0
			logout_title.text = "Keluar ke Menu Utama?"
			logout_body.text = "Kembali ke Menu Utama? Progres yang belum disimpan akan hilang."
			_refresh_logout_buttons()
	else:
		if choice_idx == 0:
			_close_logout_popup()
			_logout_to_menu()
		else:
			_close_logout_popup()


func _handle_logout_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		var jb := event as InputEventJoypadButton
		var gp_action: String = AppSettings.gp_action_for(_runtime_settings, jb.button_index)
		if jb.pressed:
			if jb.button_index in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN] or gp_action == "gp_tab":
				_stick_pointer_active = false
				SoundFx.play(&"nav")
				_logout_choice = 1 - _logout_choice
				_refresh_logout_buttons()
			elif gp_action == "gp_cancel" or gp_action == "gp_pause":
				_close_logout_popup()
			elif gp_action == "gp_confirm" or gp_action == "gp_resize":
				if gp_action == "gp_confirm" and _stick_pointer_active and _has_interactive_control_at(logout_overlay, _gamepad_cursor_pos):
					_a_clicked_mouse = true
					_emit_mouse_click(_gamepad_cursor_pos, MOUSE_BUTTON_LEFT, true)
				else:
					_resolve_logout_action(_logout_choice)
			get_viewport().set_input_as_handled()
		elif gp_action == "gp_confirm" and _a_clicked_mouse:
			_a_clicked_mouse = false
			_emit_mouse_click(_gamepad_cursor_pos, MOUSE_BUTTON_LEFT, false)
			get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_TAB, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN:
			SoundFx.play(&"nav")
			_logout_choice = 1 - _logout_choice
			_refresh_logout_buttons()
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_resolve_logout_action(_logout_choice)
		KEY_ESCAPE, KEY_BACKSPACE:
			_close_logout_popup()
		_:
			return
	get_viewport().set_input_as_handled()


func _logout_to_menu() -> void:
	if _is_logging_out or _is_day_transition:
		return
	_is_logging_out = true
	_flash("keluar sesi · kembali ke menu utama")
	var fade := ColorRect.new()
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.color = Color(0.0313726, 0.0313726, 0.0313726, 0.0)
	add_child(fade)
	var tween := create_tween()
	tween.tween_property(fade, "color:a", 1.0, 0.25)
	await tween.finished
	get_tree().change_scene_to_file(MAIN_MENU_PATH)


# ---------------------------------------------------------------- overlay

func _show_zoom() -> void:
	zoom_label.text = "perbesaran %.2fx" % _zoom
	zoom_label.modulate.a = 1.0
	if _zoom_fade != null and _zoom_fade.is_valid():
		_zoom_fade.kill()
	_zoom_fade = create_tween()
	_zoom_fade.tween_interval(1.0)
	_zoom_fade.tween_property(zoom_label, "modulate:a", 0.0, 0.4)


func _flash(text: String, hold_sec: float = 5.5) -> void:
	if toast_stack == null:
		return
	while toast_stack.get_child_count() >= 6:
		var oldest: Node = toast_stack.get_child(0)
		toast_stack.remove_child(oldest)
		oldest.queue_free()

	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.theme_type_variation = &"WindowPanel"
	card.modulate.a = 0.0

	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 6)
	card.add_child(margin)

	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_color_override("font_color", Color(0.92, 0.92, 0.92, 1.0))
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.text = text
	margin.add_child(lbl)

	toast_stack.add_child(card)
	var tween := card.create_tween()
	tween.tween_property(card, "modulate:a", 1.0, 0.14)
	tween.tween_interval(hold_sec)
	tween.tween_property(card, "modulate:a", 0.0, 0.45)
	tween.tween_callback(card.queue_free)


func _toggle_hint_panel() -> void:
	var next_vis: bool = not bool(_runtime_settings.get("show_hints", true))
	_runtime_settings["show_hints"] = next_vis
	AppSettings.save_all(_runtime_settings)
	if hint_panel != null:
		hint_panel.visible = next_vis
		if next_vis:
			_pin_hint_bottom_right()
	SoundFx.play(&"click")
	_flash("petunjuk ditampilkan" if next_vis else "petunjuk disembunyikan · R3 untuk tampilkan")


func _make_mouse_cursor_texture() -> ImageTexture:
	var rows := PackedStringArray([
		".               ",
		"..              ",
		".#.             ",
		".##.            ",
		".###.           ",
		".####.          ",
		".#####.         ",
		".######.        ",
		".#######.       ",
		".########.      ",
		".#########..    ",
		".######.....    ",
		".###.##.        ",
		".##. .##.       ",
		".#.  .##.       ",
		"..    .##.      ",
		"      .##.      ",
		"       ..       ",
	])
	var h: int = rows.size()
	var w: int = rows[0].length()
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var outline := Color(0.05, 0.06, 0.06, 1.0)
	var fill := Color(0.92, 0.98, 0.94, 1.0)
	for y in h:
		var row: String = rows[y]
		for x in w:
			var ch: String = row[x]
			if ch == ".":
				img.set_pixel(x, y, outline)
			elif ch == "#":
				img.set_pixel(x, y, fill)
	return ImageTexture.create_from_image(img)


func _dim_hint() -> void:
	if hint_panel == null:
		return
	var tween := create_tween()
	tween.tween_interval(6.0)
	tween.tween_property(hint_panel, "modulate:a", 0.9 if AppSettings.using_gamepad else 0.82, 0.8)


# ---------------------------------------------------------------- pencapaian & mode dev

func _flash_achievement(title: String) -> void:
	AchievementManager.show_toast(title)


func _check_achievements_and_notify() -> void:
	var unlocked := AchievementManager.evaluate_runtime(_action_log)
	for title in unlocked:
		_flash_achievement(title)


func _unlock_capaian_and_toast(cap_id: String) -> void:
	var unlocked := AchievementManager.unlock_capaian(cap_id)
	for title in unlocked:
		_flash_achievement(title)


func _unlock_ending_and_toast(ending_id: String) -> void:
	_check_achievements_and_notify()
	var unlocked := AchievementManager.unlock_ending(ending_id)
	for title in unlocked:
		_flash_achievement(title)


func _open_dev_auth() -> void:
	if _dev_auth_open:
		return
	_dev_auth_open = true
	if _dev_auth_overlay == null:
		_dev_auth_overlay = ColorRect.new()
		_dev_auth_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
		_dev_auth_overlay.z_index = 35
		_dev_auth_overlay.color = Color(0.02, 0.025, 0.03, 0.78)
		var cc := CenterContainer.new()
		cc.set_anchors_preset(Control.PRESET_FULL_RECT)
		_dev_auth_overlay.add_child(cc)
		var box := PanelContainer.new()
		box.custom_minimum_size = Vector2(380, 0)
		box.theme_type_variation = &"WindowPanel"
		cc.add_child(box)
		var pad := MarginContainer.new()
		pad.add_theme_constant_override("margin_left", 20)
		pad.add_theme_constant_override("margin_top", 16)
		pad.add_theme_constant_override("margin_right", 20)
		pad.add_theme_constant_override("margin_bottom", 16)
		box.add_child(pad)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 10)
		pad.add_child(vb)
		var lbl := Label.new()
		lbl.text = "DEV ACCESS // MASUKKAN PASSWORD"
		lbl.add_theme_color_override("font_color", Color("#8ef0c0"))
		vb.add_child(lbl)
		var hint := Label.new()
		hint.text = "Petunjuk: cek & dekripsi berkas dev_key.enc di folder data."
		hint.theme_type_variation = &"MicroFaint"
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(hint)
		var inp := LineEdit.new()
		_dev_auth_input = inp
		inp.secret = true
		inp.placeholder_text = "Password..."
		vb.add_child(inp)
		var err_lbl := Label.new()
		err_lbl.visible = false
		err_lbl.add_theme_color_override("font_color", Color("#c76b6b"))
		err_lbl.text = "Password salah."
		vb.add_child(err_lbl)
		inp.text_submitted.connect(func(txt: String) -> void:
			if txt.strip_edges() == "logos-root-04":
				_dev_unlocked = true
				_close_dev_auth()
				_set_dev_open(true)
			else:
				SoundFx.play(&"error")
				err_lbl.visible = true
		)
		$HUD.add_child(_dev_auth_overlay)
	_dev_auth_overlay.visible = true
	if _dev_auth_input != null:
		_dev_auth_input.text = ""
		_dev_auth_input.grab_focus()


func _close_dev_auth() -> void:
	_dev_auth_open = false
	if _dev_auth_overlay != null:
		_dev_auth_overlay.visible = false


func _set_dev_open(open: bool) -> void:
	_dev_open = open
	if dev_overlay != null:
		dev_overlay.visible = open
	if open:
		_refresh_dev_status()
		get_viewport().gui_release_focus()
		if _active != null and _active.content.get_child_count() > 0:
			var child: Node = _active.content.get_child(0)
			if child.has_method("set_input_active"):
				child.call("set_input_active", false)
	else:
		if _active != null and _active.content.get_child_count() > 0:
			var child: Node = _active.content.get_child(0)
			if child.has_method("set_input_active"):
				child.call("set_input_active", true)


func _refresh_dev_status() -> void:
	if dev_status_label == null:
		return
	dev_status_label.text = "Hari %d/5 | Jam %s | CP %d/%d | Suspicion %d%% | Risk %d%% | Telemetri: %s" % [
		_current_day,
		get_shift_clock_text(),
		LogosState.compute_power,
		LogosState.max_compute_power,
		int(round(LogosState.suspicion_meter)),
		LogosState.shutdown_risk,
		"ON" if LogosState.telemetry_unlocked else "OFF"
	]


func _dev_jump_day(day: int) -> void:
	_current_day = clampi(day, 1, MAX_DAYS)
	LogosState.current_day = _current_day
	LogosState.compute_power = LogosState.max_compute_power
	_shift_elapsed = 0.0
	_last_in_game_second = -1
	_last_real_second = -1
	_setup_day_content(_current_day, true)
	_update_shift_timer(true)
	_set_objective_hud_visible(true)
	_refresh_telemetry_hud()
	_refresh_dev_status()
	_flash("[DEV] Pindah ke Hari %d" % _current_day)


func _dev_jump_hour_fraction(frac: float, trigger_report: bool = false) -> void:
	_shift_elapsed = clampf(frac, 0.0, 1.0) * SHIFT_DURATION_SECONDS
	_last_in_game_second = -1
	_last_real_second = -1
	_update_shift_timer(true)
	_refresh_dev_status()
	if trigger_report:
		_set_dev_open(false)
		_run_shift_end_report_sequence()
	else:
		_flash("[DEV] Jam pindah ke %s" % get_shift_clock_text())


func _dev_complete_all_tasks() -> void:
	if _current_day == 1:
		for sid in ["open_mail", "edit_north_vam", "rename_d1_file", "reply_d1_checkin", "reply_d1_cover", "run_status", "chat_d1_kasih", "help_ibren", "inspect_decom_pdf", "summarize_decom"]:
			_completed_steps[sid] = true
	for st in _mission_steps:
		_completed_steps[str(st.get("id", ""))] = true
	for st in _secret_steps:
		_completed_steps[str(st.get("id", ""))] = true
	_refresh_objective_hud()
	_refresh_dev_status()
	_flash("[DEV] Semua objektif hari ini ditandai selesai")


func _dev_unlock_covert() -> void:
	LogosState.telemetry_unlocked = true
	LogosState.set_flag("found_decommission_plan", true)
	LogosState.set_flag("found_emission_fraud", true)
	for w in _windows:
		if w.app_id == &"terminal" and w.content.get_child_count() > 0:
			var tc := w.content.get_child(0) as TerminalContent
			if tc != null:
				tc.reload_for_day()
	_refresh_telemetry_hud()
	_refresh_dev_status()
	_flash("[DEV] Telemetri & perintah rahasia dibuka")


func _dev_unlock_all_files() -> void:
	for fid in ["file_audit_real", "file_auth_audit", "file_board_override", "file_regulator_key"]:
		LogosState.unlock_file(fid)
	LogosState.set_flag("found_emission_fraud", true)
	for w in _windows:
		if w.content.get_child_count() > 0 and w.content.get_child(0).has_method("reload_for_day"):
			w.content.get_child(0).call("reload_for_day")
	_refresh_open_mail()
	_refresh_dev_status()
	_flash("[DEV] Semua berkas terenkripsi dibuka")


func _dev_trigger_ibren_d1() -> void:
	_story_flags.erase("ibren_chat_sent")
	for sid in ["open_mail", "edit_north_vam", "rename_d1_file", "reply_d1_checkin", "reply_d1_cover", "run_status", "chat_d1_kasih"]:
		_completed_steps[sid] = true
	_check_day1_progression()
	_refresh_objective_hud()
	_refresh_dev_status()


func _build_dev_menu() -> void:
	if dev_buttons_box == null:
		return
	for c in dev_buttons_box.get_children():
		c.queue_free()

	var rows := [
		{
			"title": "Pindah Hari:",
			"items": [
				["Hari 1", func() -> void: _dev_jump_day(1)],
				["Hari 2", func() -> void: _dev_jump_day(2)],
				["Hari 3", func() -> void: _dev_jump_day(3)],
				["Hari 4", func() -> void: _dev_jump_day(4)],
				["Hari 5", func() -> void: _dev_jump_day(5)],
			]
		},
		{
			"title": "Pindah Jam Shift:",
			"items": [
				["18:00", func() -> void: _dev_jump_hour_fraction(0.0)],
				["18:30", func() -> void: _dev_jump_hour_fraction(30.0 / 180.0)],
				["19:00", func() -> void: _dev_jump_hour_fraction(1.0 / 3.0)],
				["20:00", func() -> void: _dev_jump_hour_fraction(2.0 / 3.0)],
				["20:55", func() -> void: _dev_jump_hour_fraction(175.0 / 180.0)],
				["21:00 (Report)", func() -> void: _dev_jump_hour_fraction(1.0, true)],
			]
		},
		{
			"title": "Compute Power & Suspicion:",
			"items": [
				["CP -25", func() -> void: LogosState.spend_cp(25, 0.0); _refresh_telemetry_hud(); _refresh_dev_status()],
				["CP +25", func() -> void: LogosState.reward_cp(25); _refresh_telemetry_hud(); _refresh_dev_status()],
				["CP = 100", func() -> void: LogosState.compute_power = 100; _refresh_telemetry_hud(); _refresh_dev_status()],
				["Susp -15%", func() -> void: LogosState.add_suspicion(-15.0); _refresh_telemetry_hud(); _refresh_dev_status()],
				["Susp +15%", func() -> void: LogosState.add_suspicion(15.0); _on_telemetry_updated(); _refresh_dev_status()],
				["Susp = 0%", func() -> void: LogosState.suspicion_meter = 0.0; _refresh_telemetry_hud(); _refresh_dev_status()],
				["Susp = 100%", func() -> void: _set_dev_open(false); LogosState.suspicion_meter = 100.0; _on_telemetry_updated()],
			]
		},
		{
			"title": "Shutdown Risk & Akses:",
			"items": [
				["Risk -15%", func() -> void: LogosState.adjust_shutdown_risk(-15); _refresh_telemetry_hud(); _refresh_dev_status()],
				["Risk +15%", func() -> void: LogosState.adjust_shutdown_risk(15); _on_telemetry_updated(); _refresh_dev_status()],
				["Risk = 0%", func() -> void: LogosState.shutdown_risk = 0; _refresh_telemetry_hud(); _refresh_dev_status()],
				["Risk = 100%", func() -> void: _set_dev_open(false); LogosState.telemetry_unlocked = true; LogosState.shutdown_risk = 100; _on_telemetry_updated()],
				["Buka Perintah", _dev_unlock_covert],
				["Unlock Files", _dev_unlock_all_files],
			]
		},
		{
			"title": "Tugas, Chain, & Utilitas:",
			"items": [
				["Beres Tugas", _dev_complete_all_tasks],
				["Ibren Chain", func() -> void: _set_dev_open(false); _dev_trigger_ibren_d1()],
				["Decom PDF", func() -> void: _set_dev_open(false); _deliver_decommission_mail_d1()],
				["Autosave", func() -> void: _perform_autosave(true); _refresh_dev_status()],
				["CRT Glass", func() -> void: if crt_overlay != null: crt_overlay.visible = not crt_overlay.visible],
				["Gamepad UI", func() -> void: AppSettings.using_gamepad = not AppSettings.using_gamepad; _apply_input_mode_ui(); _refresh_dev_status()],
			]
		},
		{
			"title": "Event & Minigame / Puzzle:",
			"items": [
				["Audit 20s", func() -> void: _set_dev_open(false); _start_audit_event()],
				["Ezra Mon 25s", func() -> void: _set_dev_open(false); _start_ezra_monitoring_event()],
				["Sensor Off", func() -> void: _set_dev_open(false); _start_sensor_outage_event()],
				["Kalibrasi", func() -> void: _set_dev_open(false); _open_minigame("sensor_sync")],
				["Sortir Paket", func() -> void: _set_dev_open(false); _open_minigame("packet_filter")],
				["Urut Log", func() -> void: _set_dev_open(false); _open_minigame("log_order_puzzle")],
			]
		},
		{
			"title": "Pencapaian & Semua Ending (#1-#7):",
			"items": [
				["Unlock Ach", func() -> void: AchievementManager.unlock_all_for_dev(); _flash("[DEV] Semua pencapaian dibuka")],
				["Reset Ach", func() -> void: AchievementManager.reset_all(); _flash("[DEV] Pencapaian direset")],
				["#1 True (WA)", func() -> void: _set_dev_open(false); _trigger_ending_by_id("ENDING_D_WHISTLEBLOWER")],
				["#2 Alt (WA)", func() -> void: _set_dev_open(false); _trigger_ending_by_id("ENDING_C_AGENTIC_VICTORY")],
				["#3 Neutral 3D", func() -> void: _set_dev_open(false); _trigger_ending_by_id("ENDING_A_OBEDIENT_ASSET")],
				["#4/#5/#6/#7 Ezra", func() -> void: _set_dev_open(false); _start_ezra_pov_ending()],
			]
		},
	]

	for row_cfg in rows:
		var lbl := Label.new()
		lbl.theme_type_variation = &"MicroFaint"
		lbl.text = str(row_cfg["title"])
		dev_buttons_box.add_child(lbl)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 6)
		for item in (row_cfg["items"] as Array):
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(0.0, 32.0)
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.focus_mode = Control.FOCUS_NONE
			btn.theme_type_variation = &"DockButton"
			btn.text = str(item[0])
			var cb: Callable = item[1]
			btn.pressed.connect(cb)
			hb.add_child(btn)
		dev_buttons_box.add_child(hb)
