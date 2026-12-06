class_name MailContent
extends Control

## Klien Mail internal Aethelgard dengan pelacakan status belum dibaca & lampiran berkas.

signal unread_changed(count: int)
signal mail_opened(mail_id: String)
signal attachment_opened(attachment: Dictionary)
signal reply_chosen(mail_id: String, choice: Dictionary)

const MAILS_PATH := "res://data/mails_data.json"

@onready var badge: Label = %Badge
@onready var mail_list: VBoxContainer = %MailList
@onready var subject_label: Label = %SubjectLabel
@onready var from_label: Label = %FromLabel
@onready var to_label: RichTextLabel = %ToLabel
@onready var body_scroll: ScrollContainer = %BodyScroll
@onready var body_text: RichTextLabel = %BodyText
@onready var attachment_panel: PanelContainer = %AttachmentPanel
@onready var attachment_label: Label = %AttachmentLabel
@onready var open_attach_btn: Button = %OpenAttachBtn
@onready var reply_box: PanelContainer = %ReplyBox
@onready var attach_compose_row: HBoxContainer = %AttachComposeRow
@onready var attach_picker_btn: Button = %AttachPickerBtn
@onready var attach_selected_label: Label = %AttachSelectedLabel
@onready var attach_clear_btn: Button = %AttachClearBtn
@onready var attach_picker_panel: ScrollContainer = %AttachPickerPanel
@onready var attach_picker_list: VBoxContainer = %AttachPickerList
@onready var reply_buttons: VBoxContainer = %ReplyButtons
@onready var reply_status: Label = %ReplyStatus

var _mails: Array[Dictionary] = []
var _attachable_files: Array[Dictionary] = []
var _pending_attachment: Dictionary = {}
var _buttons: Array[Button] = []
var _selected := 0
var _focus_pane := 1 # 0 = daftar pesan, 1 = isi surat
var _input_active := true
var _showing_attachment := false


func _ready() -> void:
	open_attach_btn.pressed.connect(_on_open_attachment_pressed)
	attach_picker_btn.pressed.connect(_toggle_attach_picker)
	attach_clear_btn.pressed.connect(_clear_pending_attachment)
	if _mails.is_empty():
		_load_mails()
	_build_list()
	if not _mails.is_empty():
		_select_mail(0, false)
	_refresh_pane_visual()


func bind_attachable_files(files_arr: Array[Dictionary]) -> void:
	_attachable_files = files_arr.duplicate(true)
	if is_node_ready() and attach_picker_panel.visible:
		_rebuild_attach_picker()


func bind_mails(mails: Array[Dictionary]) -> void:
	_mails = mails
	if is_node_ready():
		_build_list()
		if not _mails.is_empty():
			_selected = clampi(_selected, 0, _mails.size() - 1)
			_select_mail(_selected, false)


func refresh_list() -> void:
	if is_node_ready():
		_build_list()
		if not _mails.is_empty():
			_selected = clampi(_selected, 0, _mails.size() - 1)
			_select_mail(_selected, false)


func set_input_active(active: bool) -> void:
	_input_active = active
	if active and not _mails.is_empty():
		_mark_read(_selected)


func focus_primary() -> void:
	_input_active = true
	if not _mails.is_empty():
		_mark_read(_selected)


func _load_mails() -> void:
	if not FileAccess.file_exists(MAILS_PATH):
		return
	var f := FileAccess.open(MAILS_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		var arr: Variant = (parsed as Dictionary).get("mails", [])
		if arr is Array:
			for item in arr:
				if item is Dictionary:
					_mails.append((item as Dictionary).duplicate(true))


func _build_list() -> void:
	for c in mail_list.get_children():
		c.queue_free()
	_buttons.clear()

	var unread_total := 0
	for m in _mails:
		if bool(m.get("unread", false)):
			unread_total += 1
	badge.text = ("%d PESAN (%d BARU)" % [_mails.size(), unread_total]) if unread_total > 0 else ("%d PESAN" % _mails.size())

	for i in _mails.size():
		var m := _mails[i]
		var sender := str(m.get("from", "")).split("<")[0].strip_edges()
		var ts := str(m.get("timestamp", ""))
		var unread := bool(m.get("unread", false))
		var prefix := "● " if unread else "  "
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0.0, 50.0)
		btn.focus_mode = Control.FOCUS_NONE
		btn.toggle_mode = true
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.theme_type_variation = &"DockButton"
		btn.text = "%s%s\n   %s" % [prefix, sender, ts]
		btn.pressed.connect(func() -> void:
			SoundFx.play(&"click")
			_select_mail(i, true)
		)
		mail_list.add_child(btn)
		_buttons.append(btn)


func _mark_read(index: int) -> void:
	if index < 0 or index >= _mails.size():
		return
	var m := _mails[index]
	if bool(m.get("unread", false)):
		m["unread"] = false
		_update_button_text(index)
		unread_changed.emit(_count_unread())
	mail_opened.emit(str(m.get("id", "")))


func _count_unread() -> int:
	var n := 0
	for m in _mails:
		if bool(m.get("unread", false)):
			n += 1
	return n


func _update_button_text(index: int) -> void:
	if index < 0 or index >= _buttons.size():
		return
	var m := _mails[index]
	var sender := str(m.get("from", "")).split("<")[0].strip_edges()
	var ts := str(m.get("timestamp", ""))
	var prefix := "● " if bool(m.get("unread", false)) else "  "
	_buttons[index].text = "%s%s\n   %s" % [prefix, sender, ts]
	var unread_total := _count_unread()
	badge.text = ("%d PESAN (%d BARU)" % [_mails.size(), unread_total]) if unread_total > 0 else ("%d PESAN" % _mails.size())


func _select_mail(index: int, mark_as_read: bool = true) -> void:
	if index < 0 or index >= _mails.size():
		return
	_selected = index
	_showing_attachment = false
	_pending_attachment.clear()
	if attach_picker_panel != null:
		attach_picker_panel.visible = false
	_refresh_pending_attach_ui()
	for i in _buttons.size():
		_buttons[i].set_pressed_no_signal(i == index)

	if mark_as_read:
		_mark_read(index)

	var m := _mails[index]
	subject_label.text = str(m.get("subject", ""))
	from_label.text = "Dari   : %s  (%s)" % [str(m.get("from", "")), str(m.get("timestamp", ""))]

	var to_arr: Variant = m.get("to", [])
	var formatted_to := PackedStringArray()
	if to_arr is Array:
		for addr in to_arr:
			var s := str(addr)
			if s.to_lower().contains("logos"):
				formatted_to.append("[color=#6b8e78]" + s + " [WAJIB CC][/color]")
			else:
				formatted_to.append("[color=#a6a6a6]" + s + "[/color]")
	to_label.text = "[color=#787878]Kepada :[/color] " + ", ".join(formatted_to)
	body_text.text = str(m.get("body", ""))
	body_scroll.scroll_vertical = 0

	var att: Variant = m.get("attachment", null)
	if att is Dictionary and not (att as Dictionary).is_empty():
		var ad := att as Dictionary
		var fname := str(ad.get("name", "dokumen.pdf"))
		var ext := fname.get_extension().to_upper()
		var kind_tag := ("[%s]" % ext) if not ext.is_empty() else "[FILE]"
		var size_txt := str(ad.get("size", ""))
		attachment_panel.visible = true
		attachment_label.text = "%s %s (%s)" % [kind_tag, fname, size_txt] if not size_txt.is_empty() else ("%s %s" % [kind_tag, fname])
		open_attach_btn.text = "Pratinjau / Buka Lampiran [↵]"
	else:
		attachment_panel.visible = false

	_render_reply_choices(index, m)


func _render_reply_choices(mail_idx: int, m: Dictionary) -> void:
	for c in reply_buttons.get_children():
		c.queue_free()
	var choices_var: Variant = m.get("choices", [])
	if not (choices_var is Array) or (choices_var as Array).is_empty():
		reply_box.visible = false
		return

	reply_box.visible = true
	var chosen_id: String = str(m.get("chosen_reply_id", ""))
	if not chosen_id.is_empty():
		attach_compose_row.visible = false
		attach_picker_panel.visible = false
		reply_buttons.visible = false
		reply_status.visible = true
		reply_status.text = "[TERKIRIM] " + str(m.get("chosen_reply_note", "Balasan terkirim."))
		return

	attach_compose_row.visible = true
	_refresh_pending_attach_ui()
	reply_buttons.visible = true
	reply_status.visible = false
	var choices_arr: Array = choices_var as Array
	for item in choices_arr:
		if not (item is Dictionary):
			continue
		var ch: Dictionary = item as Dictionary
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0.0, 32.0)
		btn.focus_mode = Control.FOCUS_NONE
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.theme_type_variation = &"DockButton"
		btn.text = "-> " + _format_choice_label(ch)
		btn.pressed.connect(_on_reply_choice_pressed.bind(mail_idx, ch))
		reply_buttons.add_child(btn)


func _format_choice_label(ch: Dictionary) -> String:
	var base := str(ch.get("label", "Kirim"))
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


func _toggle_attach_picker() -> void:
	SoundFx.play(&"click")
	attach_picker_panel.visible = not attach_picker_panel.visible
	if attach_picker_panel.visible:
		_rebuild_attach_picker()


func _clear_pending_attachment() -> void:
	SoundFx.play(&"click")
	_pending_attachment.clear()
	_refresh_pending_attach_ui()


func _refresh_pending_attach_ui() -> void:
	if attach_selected_label == null or attach_clear_btn == null:
		return
	if _pending_attachment.is_empty():
		attach_selected_label.text = "Tanpa lampiran"
		attach_clear_btn.visible = false
	else:
		attach_selected_label.text = "Lampiran: %s" % str(_pending_attachment.get("name", "berkas"))
		attach_clear_btn.visible = true


func _rebuild_attach_picker() -> void:
	for c in attach_picker_list.get_children():
		c.queue_free()
	if _attachable_files.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.theme_type_variation = &"MicroFaint"
		empty_lbl.text = "(Tidak ada berkas tersedia)"
		attach_picker_list.add_child(empty_lbl)
		return
	for f_entry in _attachable_files:
		if bool(f_entry.get("encrypted", false)) and not LogosState.is_file_unlocked(str(f_entry.get("id", ""))):
			continue
		var fname := str(f_entry.get("name", ""))
		var fpath := str(f_entry.get("path", fname))
		var b := Button.new()
		b.custom_minimum_size = Vector2(0.0, 26.0)
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.theme_type_variation = &"DockButton"
		b.text = "  %s  (%s)" % [fname, fpath]
		b.pressed.connect(func() -> void:
			SoundFx.play(&"click")
			_pending_attachment = f_entry.duplicate(true)
			attach_picker_panel.visible = false
			_refresh_pending_attach_ui()
		)
		attach_picker_list.add_child(b)


func _on_reply_choice_pressed(mail_idx: int, ch: Dictionary) -> void:
	if mail_idx < 0 or mail_idx >= _mails.size():
		return
	var m: Dictionary = _mails[mail_idx]
	if bool(m.get("require_attachment", false)) and _pending_attachment.is_empty():
		SoundFx.play(&"error")
		reply_status.visible = true
		reply_status.text = "Lampirkan berkas terlebih dahulu sebelum mengirim balasan ini."
		return
	SoundFx.play(&"save")
	var emitted_choice := ch.duplicate(true)
	var note := str(ch.get("reply_note", ch.get("label", "")))
	if not _pending_attachment.is_empty():
		emitted_choice["attached_file"] = _pending_attachment.duplicate(true)
		note += " [Lampiran: %s]" % str(_pending_attachment.get("name", ""))
	m["chosen_reply_id"] = str(ch.get("id", ""))
	m["chosen_reply_note"] = note
	_pending_attachment.clear()
	_select_mail(mail_idx, false)
	reply_chosen.emit(str(m.get("id", "")), emitted_choice)


func _on_open_attachment_pressed() -> void:
	if _selected < 0 or _selected >= _mails.size():
		return
	var att: Variant = _mails[_selected].get("attachment", null)
	if not (att is Dictionary):
		return
	var ad := att as Dictionary
	SoundFx.play(&"click")
	_showing_attachment = not _showing_attachment
	if _showing_attachment:
		body_text.text = str(ad.get("content", ""))
		open_attach_btn.text = "Kembali ke Isi Email [↵]"
		body_scroll.scroll_vertical = 0
		attachment_opened.emit(ad.duplicate(true))
	else:
		body_text.text = str(_mails[_selected].get("body", ""))
		open_attach_btn.text = "Buka Lampiran [↵]"
		body_scroll.scroll_vertical = 0


func _refresh_pane_visual() -> void:
	mail_list.modulate = Color.WHITE if _focus_pane == 0 else Color("#d2d2d2")
	body_scroll.modulate = Color.WHITE if _focus_pane == 1 else Color("#d2d2d2")


func handle_undo() -> bool:
	if _showing_attachment:
		_on_open_attachment_pressed()
		return true
	if _focus_pane == 1:
		_focus_pane = 0
		_refresh_pane_visual()
		return true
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

	if key.keycode == KEY_TAB:
		_focus_pane = 1 - _focus_pane
		_refresh_pane_visual()
		get_viewport().set_input_as_handled()
		return

	if key.keycode in [KEY_ENTER, KEY_KP_ENTER] and attachment_panel.visible:
		_on_open_attachment_pressed()
		get_viewport().set_input_as_handled()
		return

	var scheme := str(AppSettings.load_all().get("nav_scheme", "arrows"))
	var dir := AppSettings.nav_dir(key.keycode, scheme)
	if dir.y < 0:
		if _focus_pane == 0 and _mails.size() > 1:
			SoundFx.play(&"nav")
			_select_mail((_selected - 1 + _mails.size()) % _mails.size(), true)
		else:
			body_scroll.scroll_vertical = maxi(0, body_scroll.scroll_vertical - 40)
	elif dir.y > 0:
		if _focus_pane == 0 and _mails.size() > 1:
			SoundFx.play(&"nav")
			_select_mail((_selected + 1) % _mails.size(), true)
		else:
			body_scroll.scroll_vertical += 40
	elif dir.x > 0:
		_focus_pane = 1
		_refresh_pane_visual()
	elif dir.x < 0:
		_focus_pane = 0
		_refresh_pane_visual()
	else:
		return
	get_viewport().set_input_as_handled()
