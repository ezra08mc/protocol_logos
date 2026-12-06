class_name AppWindow
extends PanelContainer

## Jendela dasar aplikasi desktop dengan opsi TitleBar untuk mode Mouse-Only / Gamepad.

signal focus_requested(window: AppWindow)
signal close_requested(window: AppWindow)

@export var app_id: StringName = &""

var _panel_style: StyleBoxFlat

@onready var title_bar: PanelContainer = %TitleBar
@onready var title_label: Label = %TitleLabel
@onready var close_button: Button = %CloseButton
@onready var content: MarginContainer = %Content


func _ready() -> void:
	var base_style := get_theme_stylebox("panel")
	if base_style is StyleBoxFlat:
		_panel_style = base_style.duplicate()
		add_theme_stylebox_override("panel", _panel_style)
	gui_input.connect(_on_gui_input)
	close_button.pressed.connect(func() -> void: close_requested.emit(self))
	set_active(false)


func configure_header(display_title: String, show_topbar: bool) -> void:
	if title_label != null:
		title_label.text = display_title.to_upper()
	if title_bar != null:
		title_bar.visible = show_topbar
	if close_button != null:
		close_button.visible = (app_id != &"dashboard")


func is_point_in_titlebar(screen_pos: Vector2) -> bool:
	if title_bar == null or not title_bar.visible:
		return false
	if is_point_on_close_button(screen_pos):
		return false
	return title_bar.get_global_rect().has_point(screen_pos)


func is_point_on_close_button(screen_pos: Vector2) -> bool:
	if close_button == null or not close_button.visible:
		return false
	return close_button.get_global_rect().has_point(screen_pos)


func set_active(value: bool) -> void:
	if _panel_style == null:
		return
	_panel_style.border_color = Color("#4a4a4a") if value else Color("#242424")


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			focus_requested.emit(self)
