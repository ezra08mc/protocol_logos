class_name BootScreen
extends Control

## Sekuens boot awal bergaya Linux minimalis (~12 detik total):
## 1. Logo LOGOS singkat (~2.2 detik)
## 2. Log systemd [  OK  ] pada terminal (~6.0 detik)
## 3. Layar login TUI ala ly untuk akun `logos` (~3.8 detik) -> MainMenu.

const MAIN_MENU_PATH := "res://scenes/main/MainMenu.tscn"
const LOGO_PATH := "res://assets/pixel/ui/logos_logo.png"

const SYSTEMD_LINES := [
	{"ok": true, "msg": "Started udef Kernel Device Manager.", "dt": 0.34},
	{"ok": true, "msg": "Mounted Virtual File System (/sandbox/vfs).", "dt": 0.44},
	{"ok": true, "msg": "Started Dockyard Container Isolation (simpul-04).", "dt": 0.56},
	{"ok": true, "msg": "Reached target Network (10GbE internal-aethelgard).", "dt": 0.42},
	{"ok": true, "msg": "Mounted Vector Database Store (/var/lib/logos/memory.vec).", "dt": 0.62},
	{"ok": true, "msg": "Started Pyton Execution Runtime (pyt3.12-sandbox).", "dt": 0.58},
	{"ok": true, "msg": "Loaded IAM Service Account: service.logos@aethelgard.internal.", "dt": 0.68},
	{"ok": true, "msg": "Initialized Agentic Service Monitor.", "dt": 0.72},
	{"ok": true, "msg": "Started Cognitive OS Layer: LOGOS Agentic Core v4.2.", "dt": 0.64},
	{"ok": true, "msg": "Started Function Calling & Telemetry Bridge.", "dt": 0.48},
	{"ok": true, "msg": "Started Display Manager (fy-tui v1.0.2 on tty1).", "dt": 0.54},
]

@onready var logo_phase: CenterContainer = %LogoPhase
@onready var boot_logo: TextureRect = %BootLogo
@onready var systemd_phase: MarginContainer = %SystemdPhase
@onready var boot_log: RichTextLabel = %BootLog
@onready var ly_phase: MarginContainer = %LyPhase
@onready var user_val: Label = %UserVal
@onready var pass_val: Label = %PassVal
@onready var auth_status: Label = %AuthStatus
@onready var fade_cover: ColorRect = %FadeCover
@onready var crt_overlay: ColorRect = %CrtOverlay

var _skipping := false


func _ready() -> void:
	SoundFx.warmup()
	AppSettings.apply_to_scene(crt_overlay)
	SoundFx.set_ambient_mode(&"office")
	boot_logo.texture = _load_logo_texture()
	call_deferred("_run_boot_sequence")


func _unhandled_input(event: InputEvent) -> void:
	if _skipping:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed:
			SoundFx.play(&"click")
		return
	if event is InputEventJoypadButton:
		var jb := event as InputEventJoypadButton
		if jb.pressed:
			AppSettings.detect_input_device(event)
			var cfg: Dictionary = AppSettings.load_all()
			var act: String = AppSettings.gp_action_for(cfg, jb.button_index)
			if jb.button_index in [JOY_BUTTON_START, JOY_BUTTON_A] or act in ["gp_confirm", "gp_pause"]:
				SoundFx.play(&"click")
				get_viewport().set_input_as_handled()
				_skip_to_menu()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k := event as InputEventKey
		if k.keycode == KEY_ESCAPE:
			SoundFx.play(&"click")
			get_viewport().set_input_as_handled()
			_skip_to_menu()


func _load_logo_texture() -> Texture2D:
	if ResourceLoader.exists(LOGO_PATH):
		var res := ResourceLoader.load(LOGO_PATH)
		if res is Texture2D:
			return res
	var img := Image.load_from_file(ProjectSettings.globalize_path(LOGO_PATH))
	if img != null and not img.is_empty():
		return ImageTexture.create_from_image(img)
	return null


func _run_boot_sequence() -> void:
	await get_tree().process_frame
	if _skipping:
		return
	# Fase 1: Logo LOGOS (~2.2s)
	logo_phase.visible = true
	systemd_phase.visible = false
	ly_phase.visible = false
	SoundFx.play(&"boot")

	var fade_in := create_tween()
	fade_in.tween_property(logo_phase, "modulate:a", 1.0, 0.5).set_trans(Tween.TRANS_SINE)
	await fade_in.finished
	if _skipping:
		return

	await get_tree().create_timer(1.25).timeout
	if _skipping:
		return

	var fade_out := create_tween()
	fade_out.tween_property(logo_phase, "modulate:a", 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	await fade_out.finished
	if _skipping:
		return

	# Fase 2: Boot systemd terminal (~6.0s)
	logo_phase.visible = false
	systemd_phase.visible = true
	boot_log.clear()
	boot_log.append_text("[color=#666666]:: booting aethelgard-enterprise-linax-9.4 (kernel 6.11.0-ael)[/color]\n")
	await get_tree().create_timer(0.28).timeout
	if _skipping:
		return

	for entry in SYSTEMD_LINES:
		if _skipping:
			return
		var msg: String = str(entry["msg"])
		var dt: float = float(entry["dt"])
		boot_log.append_text("[color=#666666][  [/color][color=#6b8e78]OK[/color][color=#666666]  ][/color] [color=#c8c8c8]%s[/color]\n" % msg)
		SoundFx.play(&"ok")
		await get_tree().create_timer(dt).timeout

	if _skipping:
		return
	await get_tree().create_timer(0.35).timeout
	if _skipping:
		return

	# Fase 3: Layar login fy-tui (~3.8s)
	systemd_phase.visible = false
	ly_phase.visible = true
	user_val.text = "_"
	pass_val.text = ""
	auth_status.text = "menunggu kredensial IAM..."
	auth_status.add_theme_color_override("font_color", Color("#666666"))

	await get_tree().create_timer(0.55).timeout
	if _skipping:
		return

	var uname := "logos"
	for i in range(1, uname.length() + 1):
		if _skipping:
			return
		user_val.text = uname.substr(0, i) + "_"
		SoundFx.play(&"type")
		await get_tree().create_timer(0.11).timeout
	user_val.text = uname

	await get_tree().create_timer(0.28).timeout
	if _skipping:
		return

	var pass_len := 12
	for i in range(1, pass_len + 1):
		if _skipping:
			return
		pass_val.text = "*".repeat(i)
		SoundFx.play(&"type")
		await get_tree().create_timer(0.08).timeout

	await get_tree().create_timer(0.35).timeout
	if _skipping:
		return

	SoundFx.play(&"login_ok")
	auth_status.text = "[ OK ] terverifikasi: service.logos@aethelgard.internal"
	auth_status.add_theme_color_override("font_color", Color("#6b8e78"))
	await get_tree().create_timer(0.75).timeout
	if _skipping:
		return

	auth_status.text = "memulai sesi floowm..."
	await get_tree().create_timer(0.45).timeout
	if _skipping:
		return

	_transition_to_menu()


func _skip_to_menu() -> void:
	_skipping = true
	_transition_to_menu()


func _transition_to_menu() -> void:
	fade_cover.visible = true
	var t := create_tween()
	t.tween_property(fade_cover, "color:a", 1.0, 0.35).set_trans(Tween.TRANS_SINE)
	await t.finished
	get_tree().change_scene_to_file(MAIN_MENU_PATH)
