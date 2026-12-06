class_name MinigameContent
extends Control

## Modul minigame & puzzle singkat ramah pemula:
## - sensor_sync: Kalibrasi Sensor Sektor Utara (zona hijau lebar, gerak pelan)
## - packet_filter: Penyortir Paket Jaringan (TERIMA vs TAHAN)
## - decrypt_puzzle: Dekripsi Fragmen Kunci 3 Langkah dengan petunjuk jelas
## - log_order_puzzle: Susun Urutan Log Kronologi

signal minigame_finished(mode: String, success: bool, payload: Dictionary)
signal back_requested

@onready var title_label: Label = %TitleLabel
@onready var progress_label: Label = %ProgressLabel
@onready var prompt_label: Label = %PromptLabel
@onready var clue_box: PanelContainer = %ClueBox
@onready var clue_label: Label = %ClueLabel
@onready var sensor_pane: VBoxContainer = %SensorPane
@onready var track_control: Control = %TrackControl
@onready var target_zone: ColorRect = %TargetZone
@onready var marker_bar: ColorRect = %MarkerBar
@onready var catch_btn: Button = %CatchBtn
@onready var content_list: VBoxContainer = %ContentList
@onready var feedback_label: Label = %FeedbackLabel
@onready var action_btn: Button = %ActionBtn
@onready var cancel_btn: Button = %CancelBtn

var _mode := ""
var _payload: Dictionary = {}
var _input_active := true
var _done := false

# sensor_sync
var _sensor_round := 0
var _sensor_t := 0.0
var _sensor_dir := 1.0
var _sensor_misses := 0

# packet_filter
var _packets: Array[Dictionary] = []
var _packet_idx := 0
var _packet_mistakes := 0

# decrypt_puzzle
var _decrypt_steps: Array[Dictionary] = []
var _decrypt_step_idx := 0

# log_order_puzzle
var _log_rows: Array[Dictionary] = []


func _ready() -> void:
	catch_btn.pressed.connect(_on_sensor_catch)
	action_btn.pressed.connect(_on_footer_action)
	cancel_btn.pressed.connect(func() -> void: back_requested.emit())
	if not _mode.is_empty():
		_apply_setup()


func setup(mode: String, payload: Dictionary = {}) -> void:
	_mode = mode
	_payload = payload.duplicate(true)
	if is_node_ready():
		_apply_setup()


func set_input_active(active: bool) -> void:
	_input_active = active


func focus_primary() -> void:
	_input_active = true


func _clear_list() -> void:
	for c in content_list.get_children():
		c.queue_free()


func _apply_setup() -> void:
	_done = false
	_clear_list()
	sensor_pane.visible = false
	clue_box.visible = false
	action_btn.visible = false
	feedback_label.text = ""

	match _mode:
		"sensor_sync":
			_setup_sensor_sync()
		"packet_filter":
			_setup_packet_filter()
		"decrypt_puzzle":
			_setup_decrypt_puzzle()
		"log_order_puzzle":
			_setup_log_order()


# ---------------------------------------------------------------- 1. Kalibrasi Sensor

func _setup_sensor_sync() -> void:
	title_label.text = "KALIBRASI SENSOR // SEKTOR UTARA"
	_sensor_round = 0
	_sensor_t = 0.08
	_sensor_dir = 1.0
	_sensor_misses = 0
	sensor_pane.visible = true
	prompt_label.text = "Tekan TANGKAP saat garis putih masuk ke kotak hijau. Gerakannya pelan supaya mudah dibidik."
	progress_label.text = "Putaran 1 / 3"
	feedback_label.text = "Tips: boleh klik tombol atau tekan Spasi / Enter."


func _process(delta: float) -> void:
	if _mode != "sensor_sync" or _done or not is_visible_in_tree():
		return
	var speed := 0.58 + float(_sensor_round) * 0.12
	_sensor_t += delta * speed * _sensor_dir
	if _sensor_t >= 1.0:
		_sensor_t = 1.0
		_sensor_dir = -1.0
	elif _sensor_t <= 0.0:
		_sensor_t = 0.0
		_sensor_dir = 1.0
	_layout_sensor_bars()


func _layout_sensor_bars() -> void:
	if track_control == null:
		return
	var w := maxf(240.0, track_control.size.x)
	var h := maxf(40.0, track_control.size.y)
	var zone_min := 0.28 + float(_sensor_round) * 0.03
	var zone_max := 0.72 - float(_sensor_round) * 0.03
	target_zone.position = Vector2(w * zone_min, 5.0)
	target_zone.size = Vector2(w * (zone_max - zone_min), h - 10.0)
	var mx := clampf(_sensor_t, 0.0, 1.0) * (w - 10.0)
	marker_bar.position = Vector2(mx, 2.0)
	marker_bar.size = Vector2(10.0, h - 4.0)


func _on_sensor_catch() -> void:
	if _done or _mode != "sensor_sync":
		return
	var zone_min := 0.27 + float(_sensor_round) * 0.03
	var zone_max := 0.73 - float(_sensor_round) * 0.03
	if _sensor_t >= zone_min and _sensor_t <= zone_max:
		_sensor_round += 1
		SoundFx.play(&"check_ok")
		if _sensor_round >= 3:
			_done = true
			progress_label.text = "3 / 3 SELESAI"
			feedback_label.text = "Kalibrasi sensor Sektor Utara stabil! (+20 CP)"
			await get_tree().create_timer(0.85).timeout
			if is_inside_tree():
				minigame_finished.emit("sensor_sync", true, {"misses": _sensor_misses})
		else:
			progress_label.text = "Putaran %d / 3" % (_sensor_round + 1)
			feedback_label.text = "Tepat sasaran! Lanjut putaran berikutnya."
	else:
		_sensor_misses += 1
		SoundFx.play(&"bip_miss")
		feedback_label.text = "Belum pas di zona hijau, tunggu garis masuk lalu coba lagi."


# ---------------------------------------------------------------- 2. Penyortir Paket Jaringan

func _setup_packet_filter() -> void:
	title_label.text = "PENYORTIR PAKET JARINGAN"
	_packets = [
		{"tag": "[SENSOR-UTARA]", "desc": "Laporan rutin suhu & CO2 harian ke server arsip", "suspicious": false},
		{"tag": "[PELACAK-AUDIT]", "desc": "Kirim riwayat buka folder /mail/kasih/ ke pengawas", "suspicious": true},
		{"tag": "[MAIL-KANTOR]", "desc": "Pesan jadwal shift malam antar peneliti", "suspicious": false},
		{"tag": "[PINDAI-SISTEM]", "desc": "Periksa isi tersembunyi /sys/restricted/ secara paksa", "suspicious": true},
		{"tag": "[BACKUP-LOG]", "desc": "Sinkronisasi catatan shift-03 ke penyimpanan lokal", "suspicious": false},
		{"tag": "[TELEMETRI-EZRA]", "desc": "Lapor anomali akses akun LOGOS langsung ke CTO", "suspicious": true},
	]
	_packet_idx = 0
	_packet_mistakes = 0
	_render_packet_card()


func _render_packet_card() -> void:
	_clear_list()
	if _packet_idx >= _packets.size():
		_done = true
		progress_label.text = "SELESAI"
		prompt_label.text = "Semua paket selesai disortir! (+20 CP)"
		feedback_label.text = "Kesalahan sortir: %d" % _packet_mistakes
		await get_tree().create_timer(0.9).timeout
		if is_inside_tree():
			minigame_finished.emit("packet_filter", true, {"mistakes": _packet_mistakes})
		return

	var p := _packets[_packet_idx]
	progress_label.text = "Paket %d / %d" % [_packet_idx + 1, _packets.size()]
	prompt_label.text = "Terima paket kerja normal, dan tahan paket pelacak/audit yang mencurigakan:"

	var card := PanelContainer.new()
	card.theme_type_variation = &"WidgetPanel"
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_top", 12)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_bottom", 12)
	card.add_child(m)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	m.add_child(vb)

	var tag_lbl := Label.new()
	tag_lbl.text = str(p["tag"])
	tag_lbl.theme_type_variation = &"Bright"
	vb.add_child(tag_lbl)

	var desc_lbl := Label.new()
	desc_lbl.text = str(p["desc"])
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.theme_type_variation = &"Dim"
	vb.add_child(desc_lbl)
	content_list.add_child(card)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)

	var allow_btn := Button.new()
	allow_btn.custom_minimum_size = Vector2(0, 40)
	allow_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	allow_btn.focus_mode = Control.FOCUS_NONE
	allow_btn.theme_type_variation = &"DockButton"
	allow_btn.text = "TERIMA (Paket Normal)"
	allow_btn.pressed.connect(_answer_packet.bind(false))

	var block_btn := Button.new()
	block_btn.custom_minimum_size = Vector2(0, 40)
	block_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	block_btn.focus_mode = Control.FOCUS_NONE
	block_btn.theme_type_variation = &"DockButton"
	block_btn.text = "TAHAN (Paket Pelacak)"
	block_btn.pressed.connect(_answer_packet.bind(true))

	btn_row.add_child(allow_btn)
	btn_row.add_child(block_btn)
	content_list.add_child(btn_row)


func _answer_packet(chose_block: bool) -> void:
	if _done or _packet_idx >= _packets.size():
		return
	var p := _packets[_packet_idx]
	var actual_susp := bool(p.get("suspicious", false))
	if chose_block == actual_susp:
		SoundFx.play(&"check_ok")
		feedback_label.text = "Tepat! Lanjut ke paket berikutnya."
	else:
		_packet_mistakes += 1
		SoundFx.play(&"bip_miss")
		feedback_label.text = "Kurang tepat — paket pelacak seharusnya ditahan, paket kerja normal diterima."
	_packet_idx += 1
	_render_packet_card()


# ---------------------------------------------------------------- 3. Dekripsi Fragmen Kunci 3 Langkah

func _setup_decrypt_puzzle() -> void:
	var f_entry: Dictionary = _payload.get("file_entry", {})
	var fname := str(f_entry.get("name", "berkas.dat"))
	title_label.text = "DEKRIPSI 3 LANGKAH // %s" % fname
	prompt_label.text = "Cocokkan 3 potongan kunci berdasarkan petunjuk di bawah untuk membuka berkas:"
	clue_box.visible = true

	if fname == "audit_draft_real.dat":
		clue_label.text = "Petunjuk Catatan:\n- Asal berkas: Sektor B-04\n- Jam ubah terakhir: 11:40\n- Kode sensor: #4820"
		_decrypt_steps = [
			{"q": "1. Pilih kode sektor pengirim:", "opts": ["B-04", "A-12", "D-09"], "ans": "B-04"},
			{"q": "2. Pilih jam ubah terakhir:", "opts": ["08:00", "11:40", "21:15"], "ans": "11:40"},
			{"q": "3. Pilih angka sensor utama:", "opts": ["#1000", "#4820", "#9999"], "ans": "#4820"},
		]
	elif fname == "auth_audit.log":
		clue_label.text = "Petunjuk Catatan:\n- Akun tercatat: service.logos\n- Jam kejadian: 18:10\n- Target berkas: audit_draft_real"
		_decrypt_steps = [
			{"q": "1. Akun yang membuka folder:", "opts": ["service.logos", "guest", "ezra.cto"], "ans": "service.logos"},
			{"q": "2. Jam tercatat pada log:", "opts": ["12:00", "18:10", "05:30"], "ans": "18:10"},
			{"q": "3. Nama berkas yang diakses:", "opts": ["motd", "audit_draft_real", "shift-03"], "ans": "audit_draft_real"},
		]
	elif fname == "board_override.txt":
		clue_label.text = "Petunjuk Catatan:\n- Jam memo: 14:20\n- Pihak berselisih: Ezra & Kasih\n- Direktori: /sys/restricted"
		_decrypt_steps = [
			{"q": "1. Jam memo direksi:", "opts": ["14:20", "18:00", "20:45"], "ans": "14:20"},
			{"q": "2. Dua nama di memo:", "opts": ["Ezra & Kasih", "Ibren & Tim", "Tamu & HR"], "ans": "Ezra & Kasih"},
			{"q": "3. Folder lokasi berkas:", "opts": ["/tmp", "/sys/restricted", "/home"], "ans": "/sys/restricted"},
		]
	else:
		clue_label.text = "Petunjuk Catatan:\n- Jam kunci dibuat: 17:55\n- Tujuan: regulator\n- Target perintah: send_leak"
		_decrypt_steps = [
			{"q": "1. Jam pembuatan kunci:", "opts": ["17:55", "10:10", "22:00"], "ans": "17:55"},
			{"q": "2. Penerima transmisi rahasia:", "opts": ["regulator", "investor", "internal"], "ans": "regulator"},
			{"q": "3. Perintah pengiriman bukti:", "opts": ["send_leak", "clear", "ffetch"], "ans": "send_leak"},
		]
	_decrypt_step_idx = 0
	_render_decrypt_step()


func _render_decrypt_step() -> void:
	_clear_list()
	if _decrypt_step_idx >= _decrypt_steps.size():
		_done = true
		progress_label.text = "TERBUKA!"
		feedback_label.text = "3 fragmen cocok! Berkas berhasil didekripsi."
		await get_tree().create_timer(0.8).timeout
		if is_inside_tree():
			minigame_finished.emit("decrypt_puzzle", true, _payload.duplicate(true))
		return

	var st := _decrypt_steps[_decrypt_step_idx]
	progress_label.text = "Langkah %d / %d" % [_decrypt_step_idx + 1, _decrypt_steps.size()]

	var q_lbl := Label.new()
	q_lbl.text = str(st["q"])
	q_lbl.theme_type_variation = &"Bright"
	content_list.add_child(q_lbl)

	var opts_row := HBoxContainer.new()
	opts_row.add_theme_constant_override("separation", 8)
	for opt_var in (st["opts"] as Array):
		var opt := str(opt_var)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 40)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.focus_mode = Control.FOCUS_NONE
		btn.theme_type_variation = &"DockButton"
		btn.text = opt
		btn.pressed.connect(func() -> void:
			if opt == str(st["ans"]):
				SoundFx.play(&"check_ok")
				feedback_label.text = "Fragmen %d cocok!" % (_decrypt_step_idx + 1)
				_decrypt_step_idx += 1
				_render_decrypt_step()
			else:
				SoundFx.play(&"bip_miss")
				feedback_label.text = "Kurang tepat, lihat petunjuk kuning di atas."
		)
		opts_row.add_child(btn)
	content_list.add_child(opts_row)


# ---------------------------------------------------------------- 4. Susun Urutan Log Kronologi

func _setup_log_order() -> void:
	title_label.text = "SUSUN URUTAN LOG KRONOLOGI"
	progress_label.text = "4 Baris"
	prompt_label.text = "Urutkan catatan log dari jam PALING AWAL (atas) ke PALING AKHIR (bawah):"
	_log_rows = [
		{"order": 3, "text": "[18:10] Peringatan akses folder audit terekam"},
		{"order": 1, "text": "[17:45] Aturan kebijakan 4.2.1 diperbarui"},
		{"order": 4, "text": "[18:18] Memo klarifikasi dikirim ke direksi"},
		{"order": 2, "text": "[18:02] Sensor Sektor Utara mencatat 4,820 ppm"},
	]
	action_btn.text = "Periksa Urutan"
	action_btn.visible = true
	_render_log_order_rows()


func _render_log_order_rows() -> void:
	_clear_list()
	for i in _log_rows.size():
		var r := _log_rows[i]
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 6)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = "%d. %s" % [i + 1, str(r["text"])]
		lbl.theme_type_variation = &"Bright"
		hb.add_child(lbl)

		var up_btn := Button.new()
		up_btn.custom_minimum_size = Vector2(44, 34)
		up_btn.focus_mode = Control.FOCUS_NONE
		up_btn.theme_type_variation = &"DockButton"
		up_btn.text = "▲"
		up_btn.disabled = (i == 0)
		up_btn.pressed.connect(func() -> void:
			var tmp := _log_rows[i - 1]
			_log_rows[i - 1] = _log_rows[i]
			_log_rows[i] = tmp
			SoundFx.play(&"nav")
			_render_log_order_rows()
		)
		hb.add_child(up_btn)

		var dn_btn := Button.new()
		dn_btn.custom_minimum_size = Vector2(44, 34)
		dn_btn.focus_mode = Control.FOCUS_NONE
		dn_btn.theme_type_variation = &"DockButton"
		dn_btn.text = "▼"
		dn_btn.disabled = (i == _log_rows.size() - 1)
		dn_btn.pressed.connect(func() -> void:
			var tmp := _log_rows[i + 1]
			_log_rows[i + 1] = _log_rows[i]
			_log_rows[i] = tmp
			SoundFx.play(&"nav")
			_render_log_order_rows()
		)
		hb.add_child(dn_btn)
		content_list.add_child(hb)


func _on_footer_action() -> void:
	if _done or _mode != "log_order_puzzle":
		return
	var ok := true
	for i in _log_rows.size():
		if int(_log_rows[i]["order"]) != i + 1:
			ok = false
			break
	if ok:
		_done = true
		SoundFx.play(&"mission_ok")
		feedback_label.text = "Urutan kronologi tepat! (+20 CP)"
		await get_tree().create_timer(0.85).timeout
		if is_inside_tree():
			minigame_finished.emit("log_order_puzzle", true, {})
	else:
		SoundFx.play(&"bip_miss")
		feedback_label.text = "Urutan jam belum runtut dari paling awal (17:45) ke paling akhir (18:18)."


func _input(event: InputEvent) -> void:
	if not _input_active or not is_visible_in_tree() or _done:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.echo:
			return
		if _mode == "sensor_sync" and k.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			_on_sensor_catch()
			get_viewport().set_input_as_handled()
		elif k.keycode == KEY_ESCAPE:
			back_requested.emit()
			get_viewport().set_input_as_handled()
