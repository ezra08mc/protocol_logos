class_name SoundFx
extends RefCounted

## Sintesis audio minimalis berbasis AudioStreamWAV di memori (tanpa berkas eksternal).

const SAMPLE_RATE := 22050

static var _player: AudioStreamPlayer
static var _type_player: AudioStreamPlayer
static var _vo_player: AudioStreamPlayer
static var _ambient_player: AudioStreamPlayer
static var _ambient_fade_player: AudioStreamPlayer
static var _streams: Dictionary = {}
static var _ambient_streams: Dictionary = {}
static var _current_ambient: StringName = &""
static var _ambient_high := false
static var _ambient_tension := 0.0
static var _ambient_tween: Tween
static var _sfx_volume_pct := 80
static var _master_volume_pct := 80
static var _ambient_volume_pct := 75
static var _typing_sfx := true
static var _last_type_ms := 0
static var _last_nav_ms := 0


static func warmup() -> void:
	_ensure_players()
	_ensure_streams()
	_ensure_ambient_streams()


static func sync_from_settings(data: Dictionary) -> void:
	_master_volume_pct = int(data.get("master_volume", 80))
	_ambient_volume_pct = int(data.get("ambient_volume", 75))
	_sfx_volume_pct = int(data.get("sfx_volume", 80))
	_typing_sfx = bool(data.get("typing_sfx", true))
	_refresh_ambient_volume()


static func set_ambient_mode(mode: StringName, high_intensity: bool = false, tension_ratio: float = 0.0) -> void:
	_ensure_players()
	_ensure_ambient_streams()
	if _ambient_player == null:
		return
	if mode == &"":
		stop_ambient()
		return
	var stream: AudioStreamWAV = _ambient_streams.get(mode)
	if stream == null:
		return
	var mode_changed := (_current_ambient != mode)
	var intensity_changed := (_ambient_high != high_intensity) or (absf(_ambient_tension - tension_ratio) >= 0.05)
	_ambient_high = high_intensity
	_ambient_tension = clampf(tension_ratio, 0.0, 1.0)
	if not mode_changed and _ambient_player.playing:
		if intensity_changed:
			_tween_ambient_to_target(0.65)
		return
	if mode_changed and _ambient_player.playing and _ambient_fade_player != null and _ambient_player.is_inside_tree():
		# Crossfade smooth antara trek lama dan baru
		var prev_stream := _ambient_player.stream
		var prev_pos := _ambient_player.get_playback_position()
		var prev_db := _ambient_player.volume_db
		_ambient_fade_player.stream = prev_stream
		_ambient_fade_player.volume_db = prev_db
		_ambient_fade_player.play(prev_pos)

		_current_ambient = mode
		_ambient_player.stream = stream
		_ambient_player.volume_db = -50.0
		_ambient_player.play()
		if _ambient_tween != null and _ambient_tween.is_valid():
			_ambient_tween.kill()
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null:
			_ambient_tween = tree.create_tween().set_parallel(true)
			_ambient_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			_ambient_tween.tween_property(_ambient_fade_player, "volume_db", -60.0, 0.75)
			_ambient_tween.tween_property(_ambient_player, "volume_db", _target_ambient_db(), 0.75)
			_ambient_tween.chain().tween_callback(_ambient_fade_player.stop)
		return
	_current_ambient = mode
	_ambient_player.stream = stream
	_refresh_ambient_volume()
	if _ambient_player.is_inside_tree():
		_ambient_player.play()
	elif not _ambient_player.tree_entered.is_connected(_on_ambient_tree_entered):
		_ambient_player.tree_entered.connect(_on_ambient_tree_entered, CONNECT_ONE_SHOT)


static func stop_ambient() -> void:
	_current_ambient = &""
	if _ambient_tween != null and _ambient_tween.is_valid():
		_ambient_tween.kill()
	if _ambient_player != null and is_instance_valid(_ambient_player):
		_ambient_player.stop()
	if _ambient_fade_player != null and is_instance_valid(_ambient_fade_player):
		_ambient_fade_player.stop()


static func _on_ambient_tree_entered() -> void:
	if _ambient_player != null and is_instance_valid(_ambient_player) and _current_ambient != &"":
		_refresh_ambient_volume()
		_ambient_player.play()


static func _target_ambient_db() -> float:
	var master_lin := clampf(float(_master_volume_pct) / 100.0, 0.0, 1.0)
	var amb_lin := clampf(float(_ambient_volume_pct) / 100.0, 0.0, 1.0)
	var combined := master_lin * amb_lin
	if combined <= 0.005:
		return -80.0
	var base_gain := 0.085
	if _current_ambient == &"tense":
		base_gain = lerpf(0.11, 0.34, maxf(_ambient_tension, 0.65 if _ambient_high else 0.0))
	return linear_to_db(maxf(combined * base_gain, 0.001))


static func _tween_ambient_to_target(dur: float) -> void:
	if _ambient_player == null or not is_instance_valid(_ambient_player):
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		_refresh_ambient_volume()
		return
	if _ambient_tween != null and _ambient_tween.is_valid():
		_ambient_tween.kill()
	_ambient_tween = tree.create_tween()
	_ambient_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_ambient_tween.tween_property(_ambient_player, "volume_db", _target_ambient_db(), dur)


static func _refresh_ambient_volume() -> void:
	if _ambient_player == null or not is_instance_valid(_ambient_player):
		return
	_ambient_player.volume_db = _target_ambient_db()


static func play_chat_for(peer_id: String) -> void:
	match peer_id:
		"kasih":
			play(&"chat_kasih")
		"ibren":
			play(&"chat_ibren")
		"greliyani":
			play(&"chat_greliyani")
		"ezra":
			play(&"chat_ezra")
		"system":
			play(&"chat_system")
		_:
			play(&"notif")


static func play_vo_step(step_idx: int) -> void:
	if _sfx_volume_pct <= 0:
		return
	_ensure_players()
	_ensure_streams()
	if _vo_player == null or not _vo_player.is_inside_tree():
		return
	var key := StringName("vo_step_%d" % clampi(step_idx, 0, 3))
	var stream: AudioStreamWAV = _streams.get(key)
	if stream == null:
		return
	var vol_lin := clampf(float(_sfx_volume_pct) / 100.0, 0.0, 1.0)
	_vo_player.stream = stream
	_vo_player.volume_db = linear_to_db(maxf(vol_lin * 0.34, 0.001))
	_vo_player.play()


static func stop_vo() -> void:
	if _vo_player != null and is_instance_valid(_vo_player):
		_vo_player.stop()


static func play(kind: StringName) -> void:
	if _sfx_volume_pct <= 0:
		return
	var now_ms := Time.get_ticks_msec()
	if kind == &"type":
		if not _typing_sfx or now_ms - _last_type_ms < 26:
			return
		_last_type_ms = now_ms
	elif kind == &"nav":
		if now_ms - _last_nav_ms < 35:
			return
		_last_nav_ms = now_ms

	_ensure_players()
	_ensure_streams()
	var stream: AudioStreamWAV = _streams.get(kind)
	if stream == null:
		return

	var vol_lin := clampf(float(_sfx_volume_pct) / 100.0, 0.0, 1.0)
	var db := linear_to_db(maxf(vol_lin * _gain_for(kind), 0.001))
	if kind == &"type" or kind == &"nav":
		if _type_player == null or not _type_player.is_inside_tree():
			return
		_type_player.stream = stream
		_type_player.volume_db = db
		_type_player.pitch_scale = randf_range(0.95, 1.05) if kind == &"type" else 1.0
		_type_player.play()
	else:
		if _player == null or not _player.is_inside_tree():
			return
		_player.stream = stream
		_player.volume_db = db
		_player.pitch_scale = 1.0
		_player.play()


static func _gain_for(kind: StringName) -> float:
	match kind:
		&"type":
			return 0.24
		&"nav":
			return 0.18
		&"click":
			return 0.34
		&"ok":
			return 0.22
		&"boot":
			return 0.44
		&"login_ok":
			return 0.42
		&"notif":
			return 0.48
		&"save":
			return 0.42
		&"autosave":
			return 0.28
		&"mission_ok":
			return 0.4
		&"achieved":
			return 0.48
		&"shift_bell":
			return 0.46
		&"ting":
			return 0.44
		&"check_ok":
			return 0.38
		&"bip_miss":
			return 0.42
		&"error":
			return 0.4
	return 0.34


static func _ensure_players() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return
	if _player == null or not is_instance_valid(_player):
		_player = AudioStreamPlayer.new()
		_player.name = "SoundFxMain"
		tree.root.add_child.call_deferred(_player)
	if _type_player == null or not is_instance_valid(_type_player):
		_type_player = AudioStreamPlayer.new()
		_type_player.name = "SoundFxType"
		tree.root.add_child.call_deferred(_type_player)
	if _ambient_player == null or not is_instance_valid(_ambient_player):
		_ambient_player = AudioStreamPlayer.new()
		_ambient_player.name = "SoundFxAmbient"
		_ambient_player.process_mode = Node.PROCESS_MODE_ALWAYS
		tree.root.add_child.call_deferred(_ambient_player)
	if _ambient_fade_player == null or not is_instance_valid(_ambient_fade_player):
		_ambient_fade_player = AudioStreamPlayer.new()
		_ambient_fade_player.name = "SoundFxAmbientFade"
		_ambient_fade_player.process_mode = Node.PROCESS_MODE_ALWAYS
		tree.root.add_child.call_deferred(_ambient_fade_player)
	if _vo_player == null or not is_instance_valid(_vo_player):
		_vo_player = AudioStreamPlayer.new()
		_vo_player.name = "SoundFxVO"
		_vo_player.process_mode = Node.PROCESS_MODE_ALWAYS
		tree.root.add_child.call_deferred(_vo_player)


static func _ensure_ambient_streams() -> void:
	if not _ambient_streams.is_empty():
		return
	_ambient_streams[&"office"] = _build_ambient_wav(55.0, 110.0, 0.25, 0.045)
	_ambient_streams[&"tense"] = _build_ambient_wav(45.0, 67.5, 0.5, 0.065)


static func _ensure_streams() -> void:
	if not _streams.is_empty():
		return
	_streams[&"type"] = _build_tone_wav([[1180.0, 0.018]], 0.002)
	_streams[&"nav"] = _build_tone_wav([[920.0, 0.014]], 0.002)
	_streams[&"click"] = _build_tone_wav([[660.0, 0.032]], 0.004)
	_streams[&"ok"] = _build_tone_wav([[480.0, 0.022]], 0.003)
	_streams[&"boot"] = _build_tone_wav([[110.0, 0.09], [880.0, 0.055]], 0.008)
	_streams[&"login_ok"] = _build_tone_wav([[523.25, 0.06], [659.25, 0.11]], 0.006)
	_streams[&"notif"] = _build_tone_wav([[620.0, 0.075], [880.0, 0.11]], 0.006)
	_streams[&"save"] = _build_tone_wav([[520.0, 0.07], [780.0, 0.12]], 0.008)
	_streams[&"autosave"] = _build_tone_wav([[460.0, 0.045], [580.0, 0.07]], 0.006)
	_streams[&"mission_ok"] = _build_tone_wav([[523.25, 0.055], [659.25, 0.055], [783.99, 0.11]], 0.006)
	_streams[&"achieved"] = _build_tone_wav([[523.25, 0.06], [659.25, 0.06], [783.99, 0.075], [1046.5, 0.20]], 0.005)
	_streams[&"shift_bell"] = _build_tone_wav([[880.0, 0.075], [0.0, 0.055], [880.0, 0.14]], 0.004)
	_streams[&"ting"] = _build_tone_wav([[1318.5, 0.055], [1975.5, 0.22]], 0.004)
	_streams[&"check_ok"] = _build_tone_wav([[620.0, 0.035], [980.0, 0.07]], 0.003)
	_streams[&"bip_miss"] = _build_tone_wav([[295.0, 0.11]], 0.005)
	_streams[&"error"] = _build_tone_wav([[220.0, 0.09], [175.0, 0.11]], 0.006)
	_streams[&"chat_kasih"] = _build_tone_wav([[698.46, 0.055], [932.33, 0.095]], 0.005)
	_streams[&"chat_ibren"] = _build_tone_wav([[587.33, 0.045], [783.99, 0.075], [880.0, 0.08]], 0.004)
	_streams[&"chat_greliyani"] = _build_tone_wav([[523.25, 0.06], [659.25, 0.11]], 0.006)
	_streams[&"chat_ezra"] = _build_tone_wav([[293.66, 0.08], [246.94, 0.12]], 0.006)
	_streams[&"chat_system"] = _build_tone_wav([[440.0, 0.05], [440.0, 0.07]], 0.004)
	_streams[&"vo_step_0"] = _build_tone_wav([[310.0, 0.07], [370.0, 0.06], [0.0, 0.03], [420.0, 0.09], [390.0, 0.07], [0.0, 0.04], [460.0, 0.11]], 0.008)
	_streams[&"vo_step_1"] = _build_tone_wav([[340.0, 0.06], [410.0, 0.08], [380.0, 0.06], [0.0, 0.03], [480.0, 0.10]], 0.008)
	_streams[&"vo_step_2"] = _build_tone_wav([[360.0, 0.06], [330.0, 0.06], [430.0, 0.09], [0.0, 0.03], [510.0, 0.10]], 0.008)
	_streams[&"vo_step_3"] = _build_tone_wav([[390.0, 0.07], [460.0, 0.07], [520.0, 0.08], [0.0, 0.03], [620.0, 0.12]], 0.008)


static func _build_tone_wav(notes: Array, attack_sec: float) -> AudioStreamWAV:
	var total_sec := 0.0
	for n in notes:
		total_sec += float(n[1])
	var sample_count := maxi(1, int(total_sec * SAMPLE_RATE))
	var pcm := PackedByteArray()
	pcm.resize(sample_count * 2)

	var cursor := 0
	for n in notes:
		var freq: float = float(n[0])
		var dur: float = float(n[1])
		var n_samples := maxi(1, int(dur * SAMPLE_RATE))
		var atk_samples := maxi(1, int(attack_sec * SAMPLE_RATE))
		for i in n_samples:
			if cursor >= sample_count:
				break
			var t := float(i) / float(SAMPLE_RATE)
			var env := 1.0
			if i < atk_samples:
				env = float(i) / float(atk_samples)
			else:
				env = 1.0 - float(i - atk_samples) / float(maxi(1, n_samples - atk_samples))
			var sample_val := sin(TAU * freq * t) * env * 0.65
			var s16 := clampi(int(sample_val * 32767.0), -32768, 32767)
			pcm.encode_s16(cursor * 2, s16)
			cursor += 1

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = pcm
	return wav


static func _build_ambient_wav(base_hz: float, overtone_hz: float, lfo_hz: float, air_level: float) -> AudioStreamWAV:
	var loop_sec := 4.0
	var sample_count := int(loop_sec * SAMPLE_RATE)
	var pcm := PackedByteArray()
	pcm.resize(sample_count * 2)

	var rng := RandomNumberGenerator.new()
	rng.seed = int(base_hz * 100.0)
	var lp := 0.0
	var raw_air := PackedFloat32Array()
	raw_air.resize(sample_count)
	for i in sample_count:
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.045)
		raw_air[i] = lp

	var fade_samples := int(0.2 * SAMPLE_RATE)
	for i in sample_count:
		var t := float(i) / float(SAMPLE_RATE)
		var lfo := 0.85 + 0.15 * sin(TAU * lfo_hz * t)
		var hum := (sin(TAU * base_hz * t) * 0.55 + sin(TAU * overtone_hz * t) * 0.25) * lfo
		var air := raw_air[i]
		if i < fade_samples:
			var k := float(i) / float(fade_samples)
			air = lerpf(raw_air[sample_count - fade_samples + i], air, k)
		var sample_val := clampf(hum * 0.45 + air * air_level, -0.95, 0.95)
		var s16 := clampi(int(sample_val * 32767.0), -32768, 32767)
		pcm.encode_s16(i * 2, s16)

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = sample_count
	wav.data = pcm
	return wav
