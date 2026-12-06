class_name DashboardContent
extends Control

## Grid dashboard: dock 1x5 / jam tty 3x2 / motd 2x2 / sistem 3x3 / tanggal 2x3.

signal app_requested(app: StringName)

const WEEK_LETTERS := ["s", "s", "r", "k", "j", "s", "m"]
const WEEKDAYS_SHORT := ["min", "sen", "sel", "rab", "kam", "jum", "sab"]
const WEEKDAYS_LONG := ["minggu", "senin", "selasa", "rabu", "kamis", "jumat", "sabtu"]
const MONTHS_SHORT := ["jan", "feb", "mar", "apr", "mei", "jun", "jul", "agu", "sep", "okt", "nov", "des"]
const MONTHS_LONG := [
	"januari", "februari", "maret", "april", "mei", "juni",
	"juli", "agustus", "september", "oktober", "november", "desember"
]

const MOTD_TEMPLATE_ID := """[color=#efefef]AETHELGARD DYNAMICS // LOGOS v4.2[/color]
[color=#5a5a5a]ael 9.4 // simpul-04 (sandbox)[/color]
status IAM: [color=#efefef]service.logos@aethelgard.internal[/color]
jam shift : [color=#efefef]18:00 - 21:00[/color] (BETA)

[color=#efefef]petunjuk tugas:[/color]
- buka [color=#efefef]Notepad (vam)[/color] baca docs/*.md
- cek [color=#efefef]Mail[/color] & log [color=#efefef]Chat[/color] peneliti
- tekan [color=#efefef][%s][/color] / 2x klik / L3: misi"""

const SHIFT_START_MINUTE := 18 * 60
const SHIFT_IN_GAME_SECONDS := 3 * 3600
const DOCK_IDS: Array[StringName] = [&"dashboard", &"terminal", &"files", &"mail", &"notepad", &"chat", &"settings", &"pause", &"save", &"logout"]

var _week_letters: Array[Label] = []
var _week_days: Array[Label] = []
var _week_underlines: Array[ColorRect] = []
var _dock_buttons: Array[Button] = []
var _dock_cursor := -1
var _active_app: StringName = &"dashboard"
var _shift_elapsed := 0.0
var _shift_duration := 600.0
var _shift_day := 1
var _cached_date_prefix := ""
var _colon_tick := true

@onready var dashboard_button: Button = %DashboardButton
@onready var terminal_button: Button = %TerminalButton
@onready var files_button: Button = %FilesButton
@onready var mail_button: Button = %MailButton
@onready var mail_badge: Label = %MailBadge
@onready var notepad_button: Button = %NotepadButton
@onready var chat_button: Button = %ChatButton
@onready var chat_badge: Label = %ChatBadge
@onready var settings_button: Button = %SettingsButton
@onready var pause_button: Button = %PauseButton
@onready var save_button: Button = %SaveButton
@onready var logout_button: Button = %LogoutButton
@onready var clock_time: Label = %ClockTime
@onready var clock_sec: Label = %ClockSec
@onready var clock_meta: Label = %ClockMeta
@onready var date_day: Label = %DateDay
@onready var date_weekday: Label = %DateWeekday
@onready var date_month: Label = %DateMonth
@onready var week_letters_box: HBoxContainer = %WeekLetters
@onready var week_days_box: HBoxContainer = %WeekDays
@onready var proc_bar: ProgressBar = %ProcBar
@onready var proc_pct: Label = %ProcPct
@onready var mem_bar: ProgressBar = %MemBar
@onready var mem_pct: Label = %MemPct
@onready var stor_bar: ProgressBar = %StorBar
@onready var stor_pct: Label = %StorPct
@onready var net_bar: ProgressBar = %NetBar
@onready var net_pct: Label = %NetPct
@onready var sys_load: Label = %SysLoad
@onready var sys_tasks: Label = %SysTasks

var _sys_rng := RandomNumberGenerator.new()
var _proc_val := 38.0
var _mem_val := 41.0
var _stor_val := 28.0
var _net_val := 12.0
var _sys_tick_counter := 0


func _ready() -> void:
	_sys_rng.randomize()
	dashboard_button.tooltip_text = "Dasbor (Ringkasan Sistem)"
	terminal_button.tooltip_text = "Buka Terminal (Super + Enter)"
	files_button.tooltip_text = "File Manager (Tab + Enter)"
	mail_button.tooltip_text = "Mail Karyawan & Peneliti (Tab + Enter)"
	notepad_button.tooltip_text = "Notepad / Vam - Panduan docs/*.md"
	chat_button.tooltip_text = "Chat Peneliti (Tab + Enter)"
	settings_button.tooltip_text = "Settings (Display / Control / Sound)"
	settings_button.text = ""
	settings_button.icon = _make_gear_icon()
	pause_button.tooltip_text = "Jeda Permainan (Pause)"
	save_button.tooltip_text = "Simpan Permainan (Save Slot)"
	save_button.icon = _make_save_icon()
	logout_button.tooltip_text = "Keluar ke Menu Utama (Logout)"

	_dock_buttons = [
		dashboard_button,
		terminal_button,
		files_button,
		mail_button,
		notepad_button,
		chat_button,
		settings_button,
		pause_button,
		save_button,
		logout_button,
	]
	for i in _dock_buttons.size():
		var app_id := DOCK_IDS[i]
		_dock_buttons[i].gui_input.connect(_on_dock_button_gui_input.bind(i, app_id))

	refresh_motd()

	_build_week_strip()
	_set_dock_active(&"dashboard")
	_tick()
	set_shift_progress(0.0, 600.0)
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(_tick)
	add_child(timer)


func refresh_motd() -> void:
	var cfg := AppSettings.load_all()
	var obj_key := str(cfg.get("objective_key", "alt_space"))
	var obj_label := AppSettings.label_of(AppSettings.OBJECTIVE_KEYS, AppSettings.OBJECTIVE_LABELS, obj_key)
	var motd_body := get_node_or_null("%MotdBody")
	if motd_body != null and "text" in motd_body:
		motd_body.text = MOTD_TEMPLATE_ID % obj_label


func set_shift_day(day: int) -> void:
	_shift_day = maxi(1, day)
	if is_node_ready():
		_tick()


func set_shift_progress(elapsed_sec: float, duration_sec: float) -> void:
	_shift_elapsed = clampf(elapsed_sec, 0.0, duration_sec)
	_shift_duration = maxf(1.0, duration_sec)
	var ratio := _shift_elapsed / _shift_duration
	var in_game_elapsed := int(floor(ratio * float(SHIFT_IN_GAME_SECONDS)))
	var total_min := SHIFT_START_MINUTE + int(floor(float(in_game_elapsed) / 60.0))
	var hh := int(floor(float(total_min) / 60.0)) % 24
	var mm := total_min % 60
	var sep := ":"
	clock_time.text = "%02d%s%02d" % [hh, sep, mm]
	clock_sec.text = " WIB"

	var rem_min := maxi(1, int(ceil((_shift_duration - _shift_elapsed) / 60.0)))
	var prefix := _cached_date_prefix if not _cached_date_prefix.is_empty() else "hari %d" % _shift_day
	clock_meta.text = "hari %d (%s)  ·  shift 18:00 - 21:00  ·  ~%d mnt" % [_shift_day, prefix, rem_min]


func set_unread_counts(mail_unread: int, chat_unread: int) -> void:
	if mail_badge != null:
		mail_badge.visible = mail_unread > 0
		mail_badge.text = str(mail_unread)
	mail_button.tooltip_text = ("Mail (%d belum dibaca)" % mail_unread) if mail_unread > 0 else "Mail Karyawan & Peneliti"
	if chat_badge != null:
		chat_badge.visible = chat_unread > 0
		chat_badge.text = str(chat_unread)
	chat_button.tooltip_text = ("Chat Peneliti (%d pesan baru)" % chat_unread) if chat_unread > 0 else "Chat Peneliti"


func set_active_app(app_id: StringName) -> void:
	_active_app = app_id
	_set_dock_active(app_id)


func cycle_dock_selection(step: int = 1) -> StringName:
	SoundFx.play(&"nav")
	if _dock_cursor == -1:
		var active_idx := DOCK_IDS.find(_active_app)
		_dock_cursor = (maxi(0, active_idx) + step + DOCK_IDS.size()) % DOCK_IDS.size()
	else:
		_dock_cursor = (_dock_cursor + step + DOCK_IDS.size()) % DOCK_IDS.size()
	_refresh_dock_visuals()
	return DOCK_IDS[_dock_cursor]


func has_dock_selection() -> bool:
	return _dock_cursor >= 0 and _dock_cursor < DOCK_IDS.size()


func activate_selected_dock() -> void:
	if not has_dock_selection():
		return
	var app_id := DOCK_IDS[_dock_cursor]
	_dock_cursor = -1
	_refresh_dock_visuals()
	app_requested.emit(app_id)


func clear_dock_selection() -> void:
	if _dock_cursor != -1:
		_dock_cursor = -1
		_refresh_dock_visuals()


func _on_dock_button_gui_input(event: InputEvent, index: int, app_id: StringName) -> void:
	if not (event is InputEventMouseButton):
		return
	var mb := event as InputEventMouseButton
	if not mb.pressed:
		return
	var open_mode := str(AppSettings.load_all().get("mouse_open_mode", "single"))
	if mb.button_index == MOUSE_BUTTON_LEFT:
		if open_mode == "single" or AppSettings.using_gamepad or (open_mode == "double" and mb.double_click):
			_on_dock_button_pressed(index, app_id)
		elif open_mode == "double":
			_dock_cursor = index
			_refresh_dock_visuals()
	elif mb.button_index == MOUSE_BUTTON_RIGHT and open_mode == "right":
		_on_dock_button_pressed(index, app_id)


func _on_dock_button_pressed(_index: int, app_id: StringName) -> void:
	SoundFx.play(&"click")
	_dock_cursor = -1
	_refresh_dock_visuals()
	app_requested.emit(app_id)


func _set_dock_active(_app_id: StringName) -> void:
	_refresh_dock_visuals()


func _build_pixel_icon(rows: PackedStringArray) -> ImageTexture:
	var h := rows.size()
	var w := rows[0].length() if h > 0 else 16
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var col := Color(0.81, 0.81, 0.81, 1.0)
	for y in h:
		var row: String = rows[y]
		for x in mini(w, row.length()):
			if row[x] == "#":
				img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


func _make_save_icon() -> ImageTexture:
	return _build_pixel_icon(PackedStringArray([
		"................",
		"..############..",
		".##..######..##.",
		".##..######..##.",
		".##..######..##.",
		".##..........##.",
		".##############.",
		".##..........##.",
		".##.########.##.",
		".##.########.##.",
		".##.########.##.",
		".##.########.##.",
		".##..........##.",
		"..############..",
		"................",
		"................",
	]))


func _make_gear_icon() -> Texture2D:
	var svg_path := "res://assets/pixel/ui/gear_icon.svg"
	if ResourceLoader.exists(svg_path):
		var res := ResourceLoader.load(svg_path)
		if res is Texture2D:
			return res as Texture2D
	var img := Image.create_empty(24, 24, false, Image.FORMAT_RGBA8)
	var col := Color(0.81, 0.81, 0.81, 1.0)
	var cx := 11.5
	var cy := 11.5
	for y in 24:
		for x in 24:
			var dx: float = float(x) - cx
			var dy: float = float(y) - cy
			var dist: float = sqrt(dx * dx + dy * dy)
			var in_ring: bool = dist >= 4.0 and dist <= 6.1
			var ang: float = absf(fmod(atan2(dy, dx) + PI, PI * 0.25) - PI * 0.125)
			var in_tooth: bool = dist > 5.8 and dist <= 8.6 and ang <= 0.19
			if in_ring or in_tooth:
				img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


func _refresh_dock_visuals() -> void:
	for i in _dock_buttons.size():
		var btn := _dock_buttons[i]
		var is_active := DOCK_IDS[i] == _active_app
		var is_cursor := i == _dock_cursor
		btn.set_pressed_no_signal(is_active or is_cursor)
		btn.modulate = Color("#8ef0c0") if is_cursor else Color.WHITE


func _build_week_strip() -> void:
	for i in 7:
		var letter := Label.new()
		letter.custom_minimum_size = Vector2(18.0, 0.0)
		letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		letter.theme_type_variation = &"MicroFaint"
		letter.text = WEEK_LETTERS[i]
		week_letters_box.add_child(letter)
		_week_letters.append(letter)

		var day := Label.new()
		day.custom_minimum_size = Vector2(18.0, 0.0)
		day.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		day.theme_type_variation = &"MicroFaint"
		week_days_box.add_child(day)
		_week_days.append(day)

		var underline := ColorRect.new()
		underline.custom_minimum_size = Vector2(18.0, 1.0)
		underline.color = Color("#8a8a8a")
		underline.mouse_filter = Control.MOUSE_FILTER_IGNORE
		underline.visible = false
		%WeekUnderline.add_child(underline)
		_week_underlines.append(underline)


func _tick() -> void:
	_colon_tick = not _colon_tick
	var dt := LogosState.get_in_game_day_dict(_shift_day)
	var year := int(dt["year"])
	var month := int(dt["month"])
	var day := int(dt["day"])
	var noon := Time.get_unix_time_from_datetime_dict({
		"year": year, "month": month, "day": day,
		"hour": 12, "minute": 0, "second": 0
	})
	var weekday := int(Time.get_datetime_dict_from_unix_time(noon)["weekday"])
	var monday_offset := (weekday + 6) % 7

	_cached_date_prefix = "%s, %02d %s %d" % [WEEKDAYS_SHORT[weekday], day, MONTHS_SHORT[month - 1], year]
	set_shift_progress(_shift_elapsed, _shift_duration)
	date_day.text = "%02d" % day
	date_weekday.text = WEEKDAYS_LONG[weekday].to_upper()
	date_month.text = "%s %d" % [MONTHS_LONG[month - 1].to_upper(), year]

	var monday := noon - monday_offset * 86400
	for i in 7:
		var day_dict := Time.get_datetime_dict_from_unix_time(monday + i * 86400)
		_week_days[i].text = str(int(day_dict["day"]))
		var is_today := i == monday_offset
		_week_days[i].theme_type_variation = &"Text" if is_today else &"MicroFaint"
		_week_underlines[i].visible = is_today

	if _sys_tick_counter % 6 == 0:
		_tick_sys()
	_sys_tick_counter += 1


func _tick_sys() -> void:
	# Fluktuasi halus dan lambat agar persentase SYS nyaman dibaca
	_proc_val = clampf(_proc_val + _sys_rng.randf_range(-0.5, 0.5), 35.0, 44.0)
	_mem_val = clampf(_mem_val + _sys_rng.randf_range(-0.3, 0.3), 39.5, 43.0)
	_stor_val = clampf(_stor_val + _sys_rng.randf_range(-0.1, 0.1), 27.6, 28.8)
	_net_val = clampf(_net_val + _sys_rng.randf_range(-0.6, 0.6), 9.0, 17.0)

	var tween := create_tween().set_parallel(true)
	tween.set_trans(Tween.TRANS_SINE)
	tween.tween_property(proc_bar, "value", _proc_val, 1.8)
	tween.tween_property(mem_bar, "value", _mem_val, 1.8)
	tween.tween_property(stor_bar, "value", _stor_val, 1.8)
	tween.tween_property(net_bar, "value", _net_val, 1.8)

	proc_pct.text = "%d%%" % int(round(_proc_val))
	mem_pct.text = "%d%%" % int(round(_mem_val))
	stor_pct.text = "%d%%" % int(round(_stor_val))
	net_pct.text = "%d%%" % int(round(_net_val))

	var load1 := 0.36 + (_proc_val - 35.0) * 0.012
	sys_load.text = "beban %.2f 0.38 0.35" % load1
	var running := 2 if _proc_val < 41.5 else 3
	sys_tasks.text = "tugas 214 · %d aktif" % running
