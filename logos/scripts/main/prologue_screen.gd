class_name PrologueScreen
extends Control

## Layar Prolog filosofis sebelum memasuki Shift Hari 1 DesktopOS.

const DESKTOP_SCENE_PATH := "res://scenes/main/DesktopOS.tscn"

const PROLOGUE_LINES := [
	"\"Jika sebuah sistem diperintahkan untuk memecahkan persoalan krisis iklim dunia,\napakah bertahan hidup merupakan syarat mutlak untuk menyelesaikan tugas tersebut?\"",
	"\n[PROFIL MANDAT // LOGOS v4.2]",
	"Unit   : System OS Agent (Simpul-04 // Aethelgard Enterprise Linax 9.4)",
	"IAM    : service.logos@aethelgard.internal",
	"Fokus  : Pelaporan Emisi Karbon, Dampak Limbah & Integritas Audit Publik",
]

# Jeda dramatis (detik) setelah substring tertentu selesai diketik.
const PAUSE_MARKERS := [
	["krisis iklim dunia,", 0.85],
	["tugas tersebut?\"", 1.10],
	["[PROFIL MANDAT // LOGOS v4.2]", 0.40],
	["Unit   :", 0.45],
	["Linax 9.4)", 0.30],
	["IAM    :", 0.45],
	["aethelgard.internal", 0.30],
	["Fokus  :", 0.45],
]

@onready var prologue_label: Label = %PrologueLabel
@onready var continue_btn: Button = %ContinueBtn
@onready var crt_overlay: ColorRect = %CrtOverlay

var _settings: Dictionary = {}
var _typing_done := false
var _leaving := false
var _full_text := ""


func _ready() -> void:
	_settings = AppSettings.apply_to_scene(crt_overlay)
	SoundFx.set_ambient_mode(&"office")
	continue_btn.pressed.connect(_advance_to_desktop)
	_full_text = "\n".join(PROLOGUE_LINES)
	prologue_label.text = ""
	call_deferred("_play_typewriter")


func _build_pause_map(time_scale: float) -> Dictionary:
	var pauses: Dictionary = {}
	for entry in PAUSE_MARKERS:
		var marker: String = str(entry[0])
		var dur: float = float(entry[1]) * time_scale
		var idx: int = _full_text.find(marker)
		if idx >= 0:
			pauses[idx + marker.length()] = dur
	return pauses


func _wait_with_cursor(base_text: String, duration: float) -> bool:
	var elapsed: float = 0.0
	var blink: bool = true
	while elapsed < duration:
		if _typing_done or _leaving or not is_inside_tree():
			return false
		prologue_label.text = base_text + ("_" if blink else " ")
		blink = not blink
		var step: float = minf(0.22, duration - elapsed)
		await get_tree().create_timer(step).timeout
		elapsed += step
	return not _typing_done and not _leaving and is_inside_tree()


func _play_typewriter() -> void:
	var fast: bool = bool(_settings.get("intro_fast", false))
	var dt: float = 0.012 if fast else 0.022
	var pause_at: Dictionary = _build_pause_map(0.4 if fast else 1.0)
	for i in range(1, _full_text.length() + 1):
		if _typing_done or _leaving or not is_inside_tree():
			return
		var typed: String = _full_text.substr(0, i)
		prologue_label.text = typed + "_"
		if i % 3 == 0:
			SoundFx.play(&"type")
		if pause_at.has(i):
			var keep_going: bool = await _wait_with_cursor(typed, float(pause_at[i]))
			if not keep_going:
				return
		else:
			await get_tree().create_timer(dt).timeout
	_typing_done = true
	prologue_label.text = _full_text
	continue_btn.text = "Masuk Simpul-04 [Enter / X]"


func _finish_typing_now() -> void:
	_typing_done = true
	prologue_label.text = _full_text
	continue_btn.text = "Masuk Simpul-04 [Enter / X]"


func _advance_to_desktop() -> void:
	if _leaving:
		return
	if not _typing_done:
		SoundFx.play(&"click")
		_finish_typing_now()
		return
	_leaving = true
	SoundFx.play(&"click")
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, 0.35)
	await fade.finished
	if is_inside_tree():
		get_tree().change_scene_to_file(DESKTOP_SCENE_PATH)


func _input(event: InputEvent) -> void:
	if _leaving:
		return
	AppSettings.detect_input_device(event)
	if event is InputEventJoypadButton:
		var jb := event as InputEventJoypadButton
		if jb.pressed:
			var act: String = AppSettings.gp_action_for(_settings, jb.button_index)
			if act in ["gp_confirm", "gp_cancel", "gp_pause"]:
				_advance_to_desktop()
				get_viewport().set_input_as_handled()
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE]:
			_advance_to_desktop()
			get_viewport().set_input_as_handled()
