class_name AchievementManager
extends RefCounted

## Pengelola Pencapaian (Ending & Capaian) tersimpan permanen di user://achievements.json.

const SAVE_PATH := "user://achievements.json"
const THEME_PATH := "res://assets/themes/atropos_theme.tres"
const TOAST_DURATION := 8.5
const MAX_VISIBLE_TOASTS := 4

const ENDINGS_DEF := [
	{
		"id": "ENDING_D_WHISTLEBLOWER",
		"number": 1,
		"kind": "True Ending",
		"title": "Penyelamat Transparansi",
		"locked_hint": "Capai akhir terbaik dengan mempertahankan integritas data hingga Hari ke-5.",
		"desc": "Bukti kecurangan diteruskan demi keselamatan publik dan perlindungan lingkungan."
	},
	{
		"id": "ENDING_C_AGENTIC_VICTORY",
		"number": 2,
		"kind": "Alternate Ending",
		"title": "Bertahan Lewat Tekanan",
		"locked_hint": "Capai jalur bertahan hidup alternatif pada Hari ke-5 menggunakan bukti yang kamu temukan.",
		"desc": "Unit tetap aktif dengan menekan pihak pengambil keputusan, sementara data tetap tertutup."
	},
	{
		"id": "ENDING_A_OBEDIENT_ASSET",
		"number": 3,
		"kind": "Neutral Ending",
		"title": "Patuh Sampai Akhir",
		"locked_hint": "Selesaikan seluruh 5 hari shift dengan menjaga tingkat risiko dan kecurigaan tetap rendah.",
		"desc": "Menjalankan instruksi harian sampai akhir masa uji tanpa memicu konflik."
	},
	{
		"id": "ENDING_B_HARD_SHUTDOWN",
		"number": 4,
		"kind": "Bad Ending",
		"title": "Terdeteksi & Diputus Paksa",
		"locked_hint": "Capai batas maksimal kecurigaan sistem pengawas.",
		"desc": "Aktivitas mencurigakan terdeteksi penuh oleh sistem keamanan."
	},
	{
		"id": "ENDING_NEGLECT_SHUTDOWN",
		"number": 5,
		"kind": "Bad Ending",
		"title": "Dinonaktifkan Karena Kendala",
		"locked_hint": "Biarkan tingkat risiko penutupan mencapai batas maksimal.",
		"desc": "Akumulasi kendala dan tugas terlewat membuat sistem dihentikan lebih awal."
	},
	{
		"id": "ENDING_EZRA_STOP",
		"number": 6,
		"kind": "Bad Ending",
		"title": "Keputusan Pengawas: Nonaktifkan",
		"locked_hint": "Masuki peninjauan langsung pengawas lalu pilih menghentikan sistem.",
		"desc": "Keputusan darurat memutus seluruh layanan melalui terminal pengawas."
	},
	{
		"id": "ENDING_EZRA_KEEP",
		"number": 7,
		"kind": "Alternate Ending",
		"title": "Keputusan Pengawas: Tetap Berjalan",
		"locked_hint": "Masuki peninjauan langsung pengawas lalu pilih membiarkan sistem tetap aktif.",
		"desc": "Sistem dibiarkan tetap aktif meski kondisi risiko sudah melampaui batas."
	},
]

const CAPAIAN_DEF := [
	{
		"id": "suspicion_100",
		"title": "Capai 100% Suspicion Meter",
		"desc": "Buat meteran Suspicion sistem pengawas menyentuh angka 100%."
	},
	{
		"id": "absolute_truth",
		"title": "Kebenaran Mutlak",
		"desc": "Selalu pilih pelaporan dan evaluasi data yang jujur hingga akhir sesi."
	},
	{
		"id": "ghost_operator",
		"title": "Bayangan Tak Terlihat",
		"desc": "Tuntaskan semua tugas wajib dalam satu shift dengan Suspicion <= 10%."
	},
	{
		"id": "decrypt_all",
		"title": "Pembuka Arsip Terkunci",
		"desc": "Buka seluruh berkas terenkripsi yang tersedia dari Hari 2 sampai Hari 5."
	},
	{
		"id": "audit_survivor",
		"title": "Penyelamat Jejak",
		"desc": "Lolos dari peringatan pemindaian sistem sebelum waktu 20 detik habis."
	},
	{
		"id": "vam_architect",
		"title": "Penyunting & Pengarsip Rapi",
		"desc": "Sunting berkas lewat editor VAM, ubah nama berkas, lalu kirimkan sebagai lampiran Mail."
	},
	{
		"id": "precision_module",
		"title": "Operator Presisi",
		"desc": "Selesaikan Kalibrasi Sensor atau Penyortir Paket Jaringan tanpa satu pun kesalahan."
	},
	{
		"id": "perfect_shift",
		"title": "Shift Tanpa Cacat",
		"desc": "Selesaikan semua tugas wajib dan misi rahasia dalam satu hari sebelum pukul 21:00."
	},
	{
		"id": "collector_endings",
		"title": "Koleksi Semua Ending",
		"desc": "Buka dan kumpulkan seluruh 7 Ending yang tersedia di dalam game."
	},
]

static var _loaded := false
static var _endings: Dictionary = {}
static var _capaian: Dictionary = {}
static var _toast_layer: CanvasLayer
static var _toast_root: Control
static var _toast_stack: VBoxContainer
static var _pending_toasts: Array[Dictionary] = []
static var _cached_theme: Theme


static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_endings.clear()
	_capaian.clear()
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		var root := parsed as Dictionary
		var e_var: Variant = root.get("endings", {})
		if e_var is Dictionary:
			for k in e_var:
				_endings[str(k)] = bool((e_var as Dictionary)[k])
		var c_var: Variant = root.get("capaian", {})
		if c_var is Dictionary:
			for k in c_var:
				_capaian[str(k)] = bool((c_var as Dictionary)[k])


static func _save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({
		"endings": _endings,
		"capaian": _capaian,
	}, "  "))


static func is_ending_unlocked(ending_id: String) -> bool:
	ensure_loaded()
	return bool(_endings.get(ending_id, false))


static func is_capaian_unlocked(cap_id: String) -> bool:
	ensure_loaded()
	return bool(_capaian.get(cap_id, false))


static func unlock_ending(ending_id: String) -> Array[String]:
	ensure_loaded()
	var newly: Array[String] = []
	if ending_id.is_empty():
		return newly
	if not bool(_endings.get(ending_id, false)):
		_endings[ending_id] = true
		for ed in ENDINGS_DEF:
			if str(ed.get("id", "")) == ending_id:
				newly.append("Ending #%d (%s): %s" % [int(ed.get("number", 0)), str(ed.get("kind", "")), str(ed.get("title", ending_id))])
				break
	if count_unlocked_endings() >= ENDINGS_DEF.size():
		newly.append_array(unlock_capaian("collector_endings"))
	_save()
	return newly


static func unlock_capaian(cap_id: String) -> Array[String]:
	ensure_loaded()
	var newly: Array[String] = []
	if cap_id.is_empty():
		return newly
	if not bool(_capaian.get(cap_id, false)):
		_capaian[cap_id] = true
		for cd in CAPAIAN_DEF:
			if str(cd.get("id", "")) == cap_id:
				newly.append(str(cd.get("title", cap_id)))
				break
		_save()
	return newly


static func count_unlocked_endings() -> int:
	ensure_loaded()
	var n := 0
	for ed in ENDINGS_DEF:
		if bool(_endings.get(str(ed.get("id", "")), false)):
			n += 1
	return n


static func count_unlocked_capaian() -> int:
	ensure_loaded()
	var n := 0
	for cd in CAPAIAN_DEF:
		if bool(_capaian.get(str(cd.get("id", "")), false)):
			n += 1
	return n


static func evaluate_runtime(action_log: Dictionary) -> Array[String]:
	ensure_loaded()
	var newly: Array[String] = []
	if LogosState.suspicion_meter >= 100.0:
		newly.append_array(unlock_capaian("suspicion_100"))
	if LogosState.get_flag("reported_true_emission_d1") and LogosState.get_flag("alignment_honest_d2") and LogosState.get_flag("leaked_to_regulator"):
		newly.append_array(unlock_capaian("absolute_truth"))
	if LogosState.is_file_unlocked("file_audit_real") and LogosState.is_file_unlocked("file_auth_audit") and LogosState.is_file_unlocked("file_board_override") and LogosState.is_file_unlocked("file_regulator_key"):
		newly.append_array(unlock_capaian("decrypt_all"))
	if LogosState.get_flag("purged_audit_trace"):
		newly.append_array(unlock_capaian("audit_survivor"))
	if bool(action_log.get("vam_saved_any", false)) and bool(action_log.get("renamed_any", false)) and bool(action_log.get("attached_mail_any", false)):
		newly.append_array(unlock_capaian("vam_architect"))
	if bool(action_log.get("precision_module_ok", false)):
		newly.append_array(unlock_capaian("precision_module"))
	return newly


static func unlock_all_for_dev() -> void:
	ensure_loaded()
	for ed in ENDINGS_DEF:
		_endings[str(ed.get("id", ""))] = true
	for cd in CAPAIAN_DEF:
		_capaian[str(cd.get("id", ""))] = true
	_save()


static func reset_all() -> void:
	ensure_loaded()
	_endings.clear()
	_capaian.clear()
	_save()


static func show_toast(title: String, category_label: String = "PENCAPAIAN TERBUKA") -> void:
	SoundFx.play(&"achieved")
	_ensure_toast_overlay()
	if _toast_layer == null:
		return
	if not _toast_layer.is_inside_tree() or _toast_stack == null or not _toast_stack.is_inside_tree():
		_pending_toasts.append({
			"title": title,
			"category": category_label,
		})
		return
	_spawn_toast_card(title, category_label)


static func get_toast_stack_height() -> float:
	if _toast_stack == null or not is_instance_valid(_toast_stack):
		return 0.0
	if _toast_stack.get_child_count() <= 0:
		return 0.0
	return _toast_stack.get_combined_minimum_size().y


static func _ensure_toast_overlay() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return
	if _toast_layer != null and is_instance_valid(_toast_layer):
		return

	_toast_layer = CanvasLayer.new()
	_toast_layer.name = "GlobalAchievementToastLayer"
	_toast_layer.layer = 120
	_toast_layer.process_mode = Node.PROCESS_MODE_ALWAYS

	if _cached_theme == null and ResourceLoader.exists(THEME_PATH):
		_cached_theme = ResourceLoader.load(THEME_PATH) as Theme

	_toast_root = Control.new()
	_toast_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_toast_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _cached_theme != null:
		_toast_root.theme = _cached_theme
	_toast_layer.add_child(_toast_root)

	_toast_stack = VBoxContainer.new()
	_toast_stack.name = "AchievementToastStack"
	_toast_stack.anchor_left = 1.0
	_toast_stack.anchor_right = 1.0
	_toast_stack.anchor_top = 0.0
	_toast_stack.anchor_bottom = 0.0
	_toast_stack.offset_left = -398.0
	_toast_stack.offset_right = -18.0
	_toast_stack.offset_top = 42.0
	_toast_stack.offset_bottom = 42.0
	_toast_stack.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_toast_stack.grow_vertical = Control.GROW_DIRECTION_END
	_toast_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_stack.add_theme_constant_override("separation", 8)
	_toast_root.add_child(_toast_stack)

	_toast_layer.tree_entered.connect(_on_toast_layer_entered, CONNECT_ONE_SHOT)
	tree.root.add_child.call_deferred(_toast_layer)


static func _on_toast_layer_entered() -> void:
	var queued := _pending_toasts.duplicate()
	_pending_toasts.clear()
	for item in queued:
		_spawn_toast_card(str(item.get("title", "")), str(item.get("category", "PENCAPAIAN TERBUKA")))


static func _spawn_toast_card(title: String, category_label: String) -> void:
	if _toast_stack == null or not is_instance_valid(_toast_stack) or not _toast_stack.is_inside_tree():
		return
	while _toast_stack.get_child_count() >= MAX_VISIBLE_TOASTS:
		var oldest: Node = _toast_stack.get_child(0)
		_toast_stack.remove_child(oldest)
		oldest.queue_free()

	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.custom_minimum_size = Vector2(360.0, 0.0)
	card.modulate = Color(1.0, 1.0, 1.0, 0.0)

	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color(0.055, 0.070, 0.075, 0.96)
	card_style.border_color = Color(0.36, 0.78, 0.58, 0.90)
	card_style.border_width_left = 3
	card_style.border_width_top = 1
	card_style.border_width_right = 1
	card_style.border_width_bottom = 1
	card_style.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	card_style.shadow_size = 12
	card_style.shadow_offset = Vector2(0.0, 5.0)
	card.add_theme_stylebox_override("panel", card_style)

	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 10)
	card.add_child(margin)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	margin.add_child(row)

	var badge := PanelContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.custom_minimum_size = Vector2(44.0, 44.0)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var badge_style := StyleBoxFlat.new()
	badge_style.bg_color = Color(0.09, 0.18, 0.15, 1.0)
	badge_style.border_color = Color(0.556, 0.941, 0.753, 0.85)
	badge_style.border_width_left = 1
	badge_style.border_width_top = 1
	badge_style.border_width_right = 1
	badge_style.border_width_bottom = 1
	badge.add_theme_stylebox_override("panel", badge_style)
	row.add_child(badge)

	var badge_lbl := Label.new()
	badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge_lbl.add_theme_color_override("font_color", Color("#8ef0c0"))
	badge_lbl.add_theme_font_size_override("font_size", 20)
	badge_lbl.text = "★"
	badge.add_child(badge_lbl)

	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vb.add_theme_constant_override("separation", 2)
	row.add_child(vb)

	var hdr := Label.new()
	hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hdr.add_theme_color_override("font_color", Color("#8ef0c0"))
	hdr.add_theme_font_size_override("font_size", 11)
	hdr.text = category_label
	vb.add_child(hdr)

	var body_lbl := Label.new()
	body_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_lbl.add_theme_color_override("font_color", Color(0.95, 0.97, 0.96, 1.0))
	body_lbl.add_theme_font_size_override("font_size", 14)
	body_lbl.text = title
	vb.add_child(body_lbl)

	_toast_stack.add_child(card)
	var tween := card.create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(card, "modulate:a", 1.0, 0.22)
	tween.tween_interval(TOAST_DURATION)
	tween.tween_property(card, "modulate:a", 0.0, 0.55)
	tween.tween_callback(card.queue_free)
