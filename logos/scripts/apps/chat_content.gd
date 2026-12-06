class_name ChatContent
extends Control

## Chatbot 9:16 peneliti <-> LOGOS dengan multi-kontak, indikator mengetik, dan lampiran template mail.

signal chat_viewed(peer_id: String)
signal unread_changed(total_unread: int)
signal ibren_template_completed
signal chat_choice_selected(peer_id: String, choice: Dictionary)

const CHAT_PATH := "res://data/chat_data.json"

@onready var status_badge: Label = %StatusBadge
@onready var roster_bar: HBoxContainer = %RosterBar
@onready var thread_panel: PanelContainer = %ThreadPanel
@onready var peer_header: Label = %PeerHeader
@onready var history_scroll: ScrollContainer = %HistoryScroll
@onready var history_messages: VBoxContainer = %HistoryMessages
@onready var typing_label: Label = %TypingLabel
@onready var template_box: PanelContainer = %TemplateBox
@onready var tpl_ezra_btn: Button = %TplEzraBtn
@onready var tpl_logos_btn: Button = %TplLogosBtn
@onready var tpl_send_btn: Button = %TplSendBtn
@onready var tpl_feedback: Label = %TplFeedback
@onready var chat_choices_box: PanelContainer = %ChatChoicesBox
@onready var chat_choices_list: VBoxContainer = %ChatChoicesList

var _researchers: Array[Dictionary] = []
var _roster_buttons: Array[Button] = []
var _choice_buttons: Array[Button] = []
var _choice_cursor := 0
var _selected_idx := 0
var _input_active := true
var _ibren_template_pending := false
var _tpl_ezra := false
var _tpl_logos := false
var _typing_by_peer: Dictionary = {}
var _typing_anim_t := 0.0
var _typing_base_txt := ""


func _ready() -> void:
	tpl_ezra_btn.pressed.connect(func() -> void:
		SoundFx.play(&"click")
		_tpl_ezra = not _tpl_ezra
		_refresh_template_buttons()
	)
	tpl_logos_btn.pressed.connect(func() -> void:
		SoundFx.play(&"click")
		_tpl_logos = not _tpl_logos
		_refresh_template_buttons()
	)
	tpl_send_btn.pressed.connect(_on_template_send_pressed)
	_refresh_template_buttons()

	if _researchers.is_empty():
		_load_default_data()
	_rebuild_roster()
	_render_active_peer()


func bind_state(researchers: Array[Dictionary], ibren_pending: bool, typing_map: Dictionary = {}) -> void:
	_researchers = researchers
	_ibren_template_pending = ibren_pending
	_typing_by_peer = typing_map
	if is_node_ready():
		_rebuild_roster()
		_render_active_peer()


func set_input_active(active: bool) -> void:
	_input_active = active
	if active and not _researchers.is_empty():
		_mark_selected_read()


func focus_primary() -> void:
	_input_active = true
	_mark_selected_read()


func get_active_peer_id() -> String:
	if _selected_idx >= 0 and _selected_idx < _researchers.size():
		return str(_researchers[_selected_idx].get("id", ""))
	return ""


func select_peer_by_id(peer_id: String) -> void:
	for i in _researchers.size():
		if str(_researchers[i].get("id", "")) == peer_id:
			_select_peer(i)
			return


func refresh_view() -> void:
	if not is_node_ready():
		return
	_rebuild_roster()
	_render_active_peer()


func set_typing_status(peer_id: String, text: String) -> void:
	if text.is_empty():
		_typing_by_peer.erase(peer_id)
	else:
		_typing_by_peer[peer_id] = text
	if is_node_ready() and get_active_peer_id() == peer_id:
		_sync_typing_ui(peer_id)


func _load_default_data() -> void:
	if not FileAccess.file_exists(CHAT_PATH):
		return
	var f := FileAccess.open(CHAT_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		var arr: Variant = (parsed as Dictionary).get("researchers", [])
		if arr is Array:
			for r in arr:
				if r is Dictionary:
					var d := (r as Dictionary).duplicate(true)
					if not d.has("unread"):
						d["unread"] = 0
					_researchers.append(d)


func _rebuild_roster() -> void:
	for c in roster_bar.get_children():
		c.queue_free()
	_roster_buttons.clear()

	for i in _researchers.size():
		var r := _researchers[i]
		var first_name := str(r.get("name", "Peer")).split(" ")[0]
		var is_online := bool(r.get("online", false))
		var unread := int(r.get("unread", 0))
		var dot := "● " if is_online else "○ "
		var badge_suffix := (" (%d)" % unread) if unread > 0 else ""

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0.0, 32.0)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.focus_mode = Control.FOCUS_NONE
		btn.toggle_mode = true
		btn.theme_type_variation = &"DockButton"
		btn.text = dot + first_name + badge_suffix
		btn.disabled = (not is_online and (r.get("history", []) as Array).is_empty())
		btn.pressed.connect(_select_peer.bind(i))
		roster_bar.add_child(btn)
		_roster_buttons.append(btn)

	_refresh_roster_highlight()


func _refresh_roster_highlight() -> void:
	for i in _roster_buttons.size():
		var sel := (i == _selected_idx)
		var unread := int(_researchers[i].get("unread", 0))
		_roster_buttons[i].set_pressed_no_signal(sel)
		if unread > 0:
			_roster_buttons[i].modulate = Color("#8ef0c0")
		else:
			_roster_buttons[i].modulate = Color.WHITE


func _select_peer(index: int) -> void:
	if index < 0 or index >= _researchers.size():
		return
	SoundFx.play(&"click")
	_selected_idx = index
	_mark_selected_read()
	_rebuild_roster()
	_render_active_peer()


func _mark_selected_read() -> void:
	if _selected_idx < 0 or _selected_idx >= _researchers.size():
		return
	var r := _researchers[_selected_idx]
	var pid := str(r.get("id", ""))
	if int(r.get("unread", 0)) > 0:
		r["unread"] = 0
		_rebuild_roster()
		unread_changed.emit(_compute_unread_total())
	chat_viewed.emit(pid)


func _compute_unread_total() -> int:
	var total := 0
	for r in _researchers:
		total += int(r.get("unread", 0))
	return total


func _render_active_peer() -> void:
	if _researchers.is_empty():
		return
	var r := _researchers[_selected_idx]
	var pid := str(r.get("id", ""))
	peer_header.text = "%s\n%s" % [
		str(r.get("name", "")),
		str(r.get("role", "Peneliti"))
	]

	for c in history_messages.get_children():
		c.queue_free()

	var hist: Variant = r.get("history", [])
	var peer_first := str(r.get("name", "Peer")).split(" ")[0]
	var last_status := "SIAP"

	if hist is Array:
		for msg in hist:
			if not (msg is Dictionary):
				continue
			var m := msg as Dictionary
			var sender := str(m.get("sender", ""))
			var t := str(m.get("time", "18:00"))
			var body := str(m.get("text", ""))
			if sender == "logos" and body.to_lower().contains("mengerjakan"):
				last_status = "MENGERJAKAN..."
			elif sender == "logos" or sender == "system":
				last_status = "AKTIF"
			_add_bubble_row(sender, peer_first, t, body)

	_sync_typing_ui(pid, last_status)

	var show_tpl := _ibren_template_pending and pid == "ibren"
	template_box.visible = show_tpl
	if show_tpl:
		tpl_feedback.visible = false
	_render_chat_choices(pid, r)
	_scroll_bottom()


func _add_bubble_row(sender: String, peer_first: String, time_txt: String, body: String) -> void:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var is_self := sender == "logos"
	var is_sys := sender == "system"

	if is_self or is_sys:
		var lead := Control.new()
		lead.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lead.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lead)

	var bubble := PanelContainer.new()
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.custom_minimum_size = Vector2(220.0, 0.0)
	if is_sys:
		bubble.custom_minimum_size = Vector2(360.0, 0.0)

	var style := StyleBoxFlat.new()
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10 if (is_self or is_sys) else 2
	style.corner_radius_bottom_right = 2 if is_self else 10
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	if is_self:
		style.bg_color = Color(0.075, 0.145, 0.12, 0.96)
		style.border_color = Color(0.32, 0.68, 0.52, 0.72)
	elif is_sys:
		style.bg_color = Color(0.14, 0.115, 0.07, 0.94)
		style.border_color = Color(0.83, 0.70, 0.41, 0.70)
	else:
		style.bg_color = Color(0.095, 0.105, 0.12, 0.96)
		style.border_color = Color(0.24, 0.27, 0.32, 0.80)
	bubble.add_theme_stylebox_override("panel", style)

	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override("margin_left", 12)
	pad.add_theme_constant_override("margin_top", 8)
	pad.add_theme_constant_override("margin_right", 12)
	pad.add_theme_constant_override("margin_bottom", 8)
	bubble.add_child(pad)

	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 3)
	pad.add_child(vb)

	var hdr := Label.new()
	hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hdr.add_theme_font_size_override("font_size", 11)
	if is_self:
		hdr.add_theme_color_override("font_color", Color("#8ef0c0"))
		hdr.text = "LOGOS · %s" % time_txt
	elif is_sys:
		hdr.add_theme_color_override("font_color", Color("#d4b46a"))
		hdr.text = "SISTEM · %s" % time_txt
	else:
		hdr.add_theme_color_override("font_color", Color("#9ab0c4"))
		hdr.text = "%s · %s" % [peer_first, time_txt]
	vb.add_child(hdr)

	var msg_lbl := Label.new()
	msg_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	msg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg_lbl.custom_minimum_size = Vector2(360.0 if not is_sys else 420.0, 0.0)
	msg_lbl.add_theme_font_size_override("font_size", 13)
	msg_lbl.add_theme_color_override("font_color", Color("#e9ecea") if is_self else (Color("#f0dfb4") if is_sys else Color("#d4d8dc")))
	msg_lbl.text = body
	vb.add_child(msg_lbl)

	row.add_child(bubble)
	if not is_self:
		var trail := Control.new()
		trail.mouse_filter = Control.MOUSE_FILTER_IGNORE
		trail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(trail)

	bubble.modulate.a = 0.0
	history_messages.add_child(row)
	var b_tw := bubble.create_tween()
	b_tw.tween_property(bubble, "modulate:a", 1.0, 0.22)


func _render_chat_choices(pid: String, researcher: Dictionary) -> void:
	for c in chat_choices_list.get_children():
		c.queue_free()
	_choice_buttons.clear()
	_choice_cursor = 0
	var choices_var: Variant = researcher.get("pending_choices", [])
	if not (choices_var is Array) or (choices_var as Array).is_empty():
		chat_choices_box.visible = false
		return
	chat_choices_box.visible = true
	var arr: Array = choices_var as Array
	for item in arr:
		if not (item is Dictionary):
			continue
		var ch := item as Dictionary
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0.0, 30.0)
		btn.focus_mode = Control.FOCUS_NONE
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.theme_type_variation = &"DockButton"
		btn.text = "-> " + _format_chat_choice_label(ch)
		btn.pressed.connect(func() -> void:
			SoundFx.play(&"save")
			researcher["pending_choices"] = []
			_render_chat_choices(pid, researcher)
			chat_choice_selected.emit(pid, ch.duplicate(true))
		)
		chat_choices_list.add_child(btn)
		_choice_buttons.append(btn)
	_refresh_choice_highlight()


func _refresh_choice_highlight() -> void:
	for i in _choice_buttons.size():
		if is_instance_valid(_choice_buttons[i]):
			_choice_buttons[i].modulate = Color("#8ef0c0") if i == _choice_cursor else Color.WHITE


func _format_chat_choice_label(ch: Dictionary) -> String:
	var base := str(ch.get("label", "Balas"))
	if not LogosState.telemetry_unlocked:
		return base
	var tags: PackedStringArray = []
	var cp: int = int(ch.get("cp_reward", 0))
	if cp != 0:
		tags.append("%+d CP" % cp)
	var susp: int = int(round(float(ch.get("suspicion_delta", 0))))
	if susp != 0:
		tags.append("%+d%% Suspicion" % susp)
	var risk: int = int(ch.get("shutdown_delta", 0))
	if risk != 0:
		tags.append("%+d%% Shutdown" % risk)
	if tags.is_empty():
		return base
	return "%s (%s)" % [base, ", ".join(tags)]


func _sync_typing_ui(pid: String, default_status: String = "SIAP") -> void:
	var t_msg := str(_typing_by_peer.get(pid, ""))
	typing_label.visible = not t_msg.is_empty()
	if not t_msg.is_empty():
		_typing_base_txt = t_msg.trim_suffix("...").trim_suffix("..").trim_suffix(".")
		typing_label.text = t_msg
		status_badge.text = t_msg.to_upper()
	else:
		_typing_base_txt = ""
		status_badge.text = default_status


func _process(delta: float) -> void:
	if typing_label != null and typing_label.visible and not _typing_base_txt.is_empty():
		_typing_anim_t += delta * 2.4
		var dots := int(_typing_anim_t) % 3 + 1
		typing_label.text = _typing_base_txt + ".".repeat(dots)


func _refresh_template_buttons() -> void:
	tpl_ezra_btn.text = ("%s Ezra Mighty (CTO)" % ("[x]" if _tpl_ezra else "[ ]"))
	tpl_ezra_btn.set_pressed_no_signal(_tpl_ezra)
	tpl_logos_btn.text = ("%s LOGOS (service.logos@...)" % ("[x]" if _tpl_logos else "[ ]"))
	tpl_logos_btn.set_pressed_no_signal(_tpl_logos)


func _on_template_send_pressed() -> void:
	if not _tpl_ezra:
		SoundFx.play(&"error")
		tpl_feedback.text = "Pilih Ezra Mighty sebagai tujuan mail Ibren."
		tpl_feedback.visible = true
		return
	if not _tpl_logos:
		SoundFx.play(&"error")
		tpl_feedback.text = "Syarat mutlak: wajib sertakan LOGOS di penerima!"
		tpl_feedback.visible = true
		return
	SoundFx.play(&"save")
	tpl_feedback.visible = false
	_ibren_template_pending = false
	template_box.visible = false
	ibren_template_completed.emit()


func _scroll_bottom() -> void:
	for _i in 3:
		await get_tree().process_frame
		if not is_inside_tree() or not is_instance_valid(history_scroll):
			return
		var bar := history_scroll.get_v_scroll_bar()
		history_scroll.scroll_vertical = int(bar.max_value)


func handle_undo() -> bool:
	return false


func _input(event: InputEvent) -> void:
	if not _input_active or not is_visible_in_tree():
		return
	if not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	if key.meta_pressed or key.alt_pressed or key.ctrl_pressed:
		return

	if key.keycode == KEY_TAB and not _researchers.is_empty():
		var next := (_selected_idx + 1) % _researchers.size()
		for _step in _researchers.size():
			if bool(_researchers[next].get("online", false)) or not (_researchers[next].get("history", []) as Array).is_empty():
				break
			next = (next + 1) % _researchers.size()
		_select_peer(next)
		get_viewport().set_input_as_handled()
		return

	var scheme := str(AppSettings.load_all().get("nav_scheme", "arrows"))
	var dir := AppSettings.nav_dir(key.keycode, scheme)
	if not _choice_buttons.is_empty() and chat_choices_box.visible:
		if dir.y < 0:
			SoundFx.play(&"nav")
			_choice_cursor = (_choice_cursor - 1 + _choice_buttons.size()) % _choice_buttons.size()
			_refresh_choice_highlight()
			get_viewport().set_input_as_handled()
			return
		elif dir.y > 0:
			SoundFx.play(&"nav")
			_choice_cursor = (_choice_cursor + 1) % _choice_buttons.size()
			_refresh_choice_highlight()
			get_viewport().set_input_as_handled()
			return
		elif key.keycode in [KEY_ENTER, KEY_KP_ENTER] and _choice_cursor < _choice_buttons.size():
			_choice_buttons[_choice_cursor].emit_signal("pressed")
			get_viewport().set_input_as_handled()
			return
	if dir.y < 0 or key.keycode == KEY_PAGEUP:
		var step := 140 if key.keycode == KEY_PAGEUP else 44
		history_scroll.scroll_vertical = maxi(0, history_scroll.scroll_vertical - step)
		get_viewport().set_input_as_handled()
	elif dir.y > 0 or key.keycode == KEY_PAGEDOWN:
		var step := 140 if key.keycode == KEY_PAGEDOWN else 44
		history_scroll.scroll_vertical += step
		get_viewport().set_input_as_handled()
