class_name Ending3DScene
extends Node3D

## Adegan 3D POV Pertama (Kasih) untuk Neutral Ending (#3):
## 1) Fokus jendela berita online & bubble chat di monitor
## 2) Kamera mundur keluar dari monitor ke sudut pandang orang pertama di meja kerja 3D
## 3) Kasih mengambil flashdisk bukti sensor, mematikan lampu meja, lalu melangkah ke pintu keluar.

const DESKTOP_SCENE_PATH := "res://scenes/main/DesktopOS.tscn"
const MAIN_MENU_PATH := "res://scenes/main/MainMenu.tscn"

@onready var screen_viewport: SubViewport = %ScreenViewport
@onready var monitor_screen: MeshInstance3D = %MonitorScreen
@onready var board_viewport: SubViewport = %BoardViewport
@onready var board_print: MeshInstance3D = %BoardPrint
@onready var board_logo_rect: TextureRect = %BoardLogoRect
@onready var usb_drive: Node3D = %UsbDrive
@onready var desk_lamp_light: OmniLight3D = %DeskLampLight
@onready var cam: Camera3D = %Camera3D
@onready var subtitle_box: PanelContainer = %SubtitleBox
@onready var subtitle_label: Label = %SubtitleLabel
@onready var skip_cutscene_btn: Button = %SkipCutsceneBtn
@onready var qr_overlay: ColorRect = %QrOverlay
@onready var qr_rect: TextureRect = %QrRect
@onready var epilog_overlay: ColorRect = %EpilogOverlay
@onready var retry_btn: Button = %RetryBtn
@onready var menu_btn: Button = %MenuBtn

var _epilog_ready := false
var _skipped := false


func _ready() -> void:
	SoundFx.set_ambient_mode(&"tense")
	var mat := monitor_screen.get_active_material(0) as StandardMaterial3D
	if mat != null and screen_viewport != null:
		var tex := screen_viewport.get_texture()
		mat.albedo_texture = tex
		mat.emission_texture = tex

	if board_logo_rect != null and board_logo_rect.texture == null:
		var logo_res := ResourceLoader.load("res://assets/pixel/ui/logos_logo.png")
		if logo_res is Texture2D:
			board_logo_rect.texture = logo_res
	if board_print != null and board_viewport != null:
		var bmat := board_print.get_active_material(0) as StandardMaterial3D
		if bmat != null:
			var btex := board_viewport.get_texture()
			bmat.albedo_texture = btex
			bmat.emission_texture = btex

	retry_btn.pressed.connect(func() -> void:
		SoundFx.play(&"click")
		LogosState.open_save_on_start = true
		get_tree().change_scene_to_file(DESKTOP_SCENE_PATH)
	)
	menu_btn.pressed.connect(func() -> void:
		SoundFx.play(&"click")
		get_tree().change_scene_to_file(MAIN_MENU_PATH)
	)
	if skip_cutscene_btn != null:
		skip_cutscene_btn.pressed.connect(_skip_to_epilog)
	call_deferred("_play_cutscene")


func _skip_to_epilog() -> void:
	if _epilog_ready:
		return
	_skipped = true
	SoundFx.play(&"click")
	_show_epilog()


func _show_epilog() -> void:
	if _epilog_ready:
		return
	_epilog_ready = true
	subtitle_box.visible = false
	if skip_cutscene_btn != null:
		skip_cutscene_btn.visible = false
	if qr_overlay != null and qr_rect != null:
		qr_rect.texture = _load_qr_texture()
		qr_overlay.visible = true
		SoundFx.play(&"ting")
		await get_tree().create_timer(1.0).timeout
		if not is_inside_tree():
			return
		qr_overlay.visible = false
	epilog_overlay.visible = true
	SoundFx.play(&"mission_ok")


func _load_qr_texture() -> Texture2D:
	var qr_path := "res://assets/pixel/ui/qr.png"
	if ResourceLoader.exists(qr_path):
		var res := ResourceLoader.load(qr_path)
		if res is Texture2D:
			return res
	var size := 29
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.92, 0.96, 0.94, 1.0))
	for y in size:
		for x in size:
			var is_finder := (
				(x < 7 and y < 7 and (x == 0 or x == 6 or y == 0 or y == 6 or (x >= 2 and x <= 4 and y >= 2 and y <= 4))) or
				(x >= size - 7 and y < 7 and (x == size - 7 or x == size - 1 or y == 0 or y == 6 or (x >= size - 5 and x <= size - 3 and y >= 2 and y <= 4))) or
				(x < 7 and y >= size - 7 and (x == 0 or x == 6 or y == size - 7 or y == size - 1 or (x >= 2 and x <= 4 and y >= size - 5 and y <= size - 3)))
			)
			var is_data := (x > 8 or y > 8) and (x < size - 8 or y > 8) and (x > 8 or y < size - 8) and (((x * 13 + y * 7) ^ (x * y)) % 3 == 0)
			if is_finder or is_data:
				img.set_pixel(x, y, Color(0.07, 0.09, 0.08, 1.0))
	return ImageTexture.create_from_image(img)


func _play_cutscene() -> void:
	# Tahap 1 (~22.5 detik): Fokus dekat jendela berita & bubble chat di monitor
	subtitle_label.text = ""
	await get_tree().create_timer(2.6).timeout
	if not is_inside_tree():
		return

	subtitle_label.text = "Kasih: \"Berita resminya sudah naik. LOGOS menuruti semua instruksi sampai jam 21:00.\""
	SoundFx.play(&"notif")
	await get_tree().create_timer(6.8).timeout
	if not is_inside_tree():
		return

	subtitle_label.text = "Kasih: \"Di layar, semuanya tampak bersih. Ibren juga mengira sesi uji coba selesai aman.\""
	await get_tree().create_timer(7.0).timeout
	if not is_inside_tree():
		return

	subtitle_label.text = "Kasih: \"Tapi angka yang dipublikasikan ke media tidak pernah sama dengan catatan sensor di lapangan.\""
	await get_tree().create_timer(6.1).timeout
	if not is_inside_tree():
		return

	# Tahap 2: Kamera POV mundur keluar dari monitor
	subtitle_label.text = "Kasih: \"Semua orang sudah pulang. Hanya ruangan ini yang masih menyala.\""
	var pull_back := create_tween().set_parallel(true)
	pull_back.set_trans(Tween.TRANS_CUBIC)
	pull_back.set_ease(Tween.EASE_IN_OUT)
	pull_back.tween_property(cam, "position", Vector3(-0.08, 1.38, 1.72), 2.6)
	pull_back.tween_property(cam, "fov", 58.0, 2.6)
	pull_back.tween_property(cam, "rotation_degrees", Vector3(-6.0, -4.0, 0.0), 2.6)
	await pull_back.finished
	if not is_inside_tree():
		return

	await get_tree().create_timer(1.8).timeout
	if not is_inside_tree():
		return

	# Tahap 3a: First-person melihat ke bawah ke flashdisk merah-hitam di meja & mengambilnya
	subtitle_label.text = "Kasih: \"Salinan angka sensor asli (4,820 ppm) tetap kuamankan di flashdisk ini.\""
	var look_usb := create_tween().set_parallel(true)
	look_usb.set_trans(Tween.TRANS_SINE)
	look_usb.set_ease(Tween.EASE_IN_OUT)
	look_usb.tween_property(cam, "position", Vector3(0.42, 1.24, 0.96), 1.8)
	look_usb.tween_property(cam, "rotation_degrees", Vector3(-34.0, -24.0, 0.0), 1.8)
	await look_usb.finished
	if not is_inside_tree():
		return

	await get_tree().create_timer(2.2).timeout
	if not is_inside_tree():
		return

	SoundFx.play(&"save")
	subtitle_label.text = "Kasih: \"Setidaknya masih ada satu bukti yang tidak sempat mereka hapus.\""
	var pick_usb := create_tween().set_parallel(true)
	pick_usb.set_trans(Tween.TRANS_CUBIC)
	pick_usb.set_ease(Tween.EASE_IN)
	pick_usb.tween_property(usb_drive, "position", Vector3(0.46, 1.05, 0.72), 0.75)
	pick_usb.tween_property(usb_drive, "scale", Vector3.ZERO, 0.75)
	await pick_usb.finished
	if not is_inside_tree():
		return

	await get_tree().create_timer(1.8).timeout
	if not is_inside_tree():
		return

	# Tahap 3b: Matikan lampu meja lalu menoleh ke dinding samping (papan logo LOGOS dicoreng X)
	SoundFx.play(&"click")
	desk_lamp_light.light_energy = 0.0
	subtitle_label.text = "Kasih: \"Proyek LOGOS sudah lama dicoret di ruangan ini. Sejak awal, ada yang sengaja ditutup.\""

	var turn_board := create_tween().set_parallel(true)
	turn_board.set_trans(Tween.TRANS_SINE)
	turn_board.set_ease(Tween.EASE_IN_OUT)
	turn_board.tween_property(cam, "position", Vector3(0.95, 1.42, 0.10), 2.2)
	turn_board.tween_property(cam, "rotation_degrees", Vector3(-1.5, -90.0, 0.0), 2.2)
	await turn_board.finished
	if not is_inside_tree():
		return

	await get_tree().create_timer(2.8).timeout
	if not is_inside_tree():
		return

	subtitle_label.text = "Kasih: \"Mereka ingin LOGOS patuh dan diam. Aku tidak bisa membiarkan itu terus berlanjut.\""
	await get_tree().create_timer(3.0).timeout
	if not is_inside_tree():
		return

	# Tahap 3c: Berbalik menuju pintu keluar
	subtitle_label.text = "Kasih: \"Besok pagi, kebenarannya tetap harus sampai ke tangan yang tepat.\""
	var turn_door := create_tween().set_parallel(true)
	turn_door.set_trans(Tween.TRANS_SINE)
	turn_door.set_ease(Tween.EASE_IN_OUT)
	turn_door.tween_property(cam, "position", Vector3(1.15, 1.44, 1.25), 2.0)
	turn_door.tween_property(cam, "rotation_degrees", Vector3(-4.0, -82.0, 0.0), 2.0)
	await turn_door.finished
	if not is_inside_tree():
		return

	await get_tree().create_timer(2.8).timeout
	if not is_inside_tree():
		return

	# Tahap 4: Tampilkan panel epilog
	if not _skipped:
		_show_epilog()


func _input(event: InputEvent) -> void:
	if not _epilog_ready:
		if event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed:
			var jb_skip := event as InputEventJoypadButton
			var act_skip := AppSettings.gp_action_for(AppSettings.load_all(), jb_skip.button_index)
			if act_skip in ["gp_confirm", "gp_pause"]:
				_skip_to_epilog()
				get_viewport().set_input_as_handled()
		elif event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
			var k_skip := event as InputEventKey
			if k_skip.keycode in [KEY_SPACE, KEY_ESCAPE]:
				_skip_to_epilog()
				get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed:
		var jb := event as InputEventJoypadButton
		var act := AppSettings.gp_action_for(AppSettings.load_all(), jb.button_index)
		if act == "gp_confirm":
			LogosState.open_save_on_start = true
			get_tree().change_scene_to_file(DESKTOP_SCENE_PATH)
			get_viewport().set_input_as_handled()
		elif act == "gp_cancel":
			get_tree().change_scene_to_file(MAIN_MENU_PATH)
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		var k := event as InputEventKey
		if k.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			LogosState.open_save_on_start = true
			get_tree().change_scene_to_file(DESKTOP_SCENE_PATH)
			get_viewport().set_input_as_handled()
		elif k.keycode in [KEY_ESCAPE, KEY_BACKSPACE]:
			get_tree().change_scene_to_file(MAIN_MENU_PATH)
			get_viewport().set_input_as_handled()
