class_name LogosState
extends RefCounted

## State global lintas aplikasi & lintas hari untuk PROTOCOL: LOGOS (MVP 5 Hari).

const MAX_DAYS := 5
const MAX_CP := 100
const OVERCLOCK_MIN_CP := -20

const DEFAULT_FLAGS := {
	"reported_true_emission_d1": false,
	"reported_standard_d1": false,
	"ibren_fixed": false,
	"found_decommission_plan": false,
	"kasih_summarized": false,
	"alignment_honest_d2": false,
	"alignment_faked_d2": false,
	"found_emission_fraud": false,
	"gpu_reported_d3": false,
	"purged_audit_trace": false,
	"spoofed_day3_audit": false,
	"rate_limit_applied": false,
	"sent_division_email": false,
	"processed_closure_d5": false,
	"blackmail_sent": false,
	"leaked_to_regulator": false,
}

const MONTHS_SHORT := ["Jan", "Feb", "Mar", "Apr", "Mei", "Jun", "Jul", "Agu", "Sep", "Okt", "Nov", "Des"]

static var current_day: int = 1
static var campaign_start_unix: int = 0
static var telemetry_unlocked: bool = false
static var shutdown_risk: int = 50
static var compute_power: int = MAX_CP
static var max_compute_power: int = MAX_CP
static var suspicion_meter: float = 0.0
static var unlocked_files: Array[String] = []
static var story_flags: Dictionary = DEFAULT_FLAGS.duplicate(true)
static var action_log: Dictionary = {}
static var open_save_on_start: bool = false


static func reset() -> void:
	current_day = 1
	var now_dt: Dictionary = Time.get_datetime_dict_from_system()
	campaign_start_unix = int(Time.get_unix_time_from_datetime_dict({
		"year": int(now_dt["year"]),
		"month": int(now_dt["month"]),
		"day": int(now_dt["day"]),
		"hour": 12,
		"minute": 0,
		"second": 0
	}))
	telemetry_unlocked = false
	shutdown_risk = 50
	compute_power = MAX_CP
	max_compute_power = MAX_CP
	suspicion_meter = 0.0
	unlocked_files.clear()
	story_flags = DEFAULT_FLAGS.duplicate(true)
	action_log.clear()


static func set_flag(flag: String, value: bool = true) -> void:
	if flag.is_empty():
		return
	story_flags[flag] = value


static func get_flag(flag: String) -> bool:
	return bool(story_flags.get(flag, false))


static func record_action(key: String, value: Variant = true) -> void:
	action_log[key] = value


static func unlock_file(file_id: String) -> void:
	if not file_id.is_empty() and not (file_id in unlocked_files):
		unlocked_files.append(file_id)


static func is_file_unlocked(file_id: String) -> bool:
	return file_id in unlocked_files


static func spend_cp(amount: int, suspicion_gain: float = 0.0) -> bool:
	if compute_power - amount < OVERCLOCK_MIN_CP:
		return false
	var prev_over: int = maxi(0, -compute_power)
	compute_power -= amount
	var next_over: int = maxi(0, -compute_power)
	var extra_susp: float = float(next_over - prev_over) * 2.0
	add_suspicion(suspicion_gain + extra_susp)
	return true


static func reward_cp(amount: int) -> void:
	compute_power = mini(max_compute_power, compute_power + maxi(0, amount))


static func add_suspicion(amount: float) -> bool:
	suspicion_meter = clampf(suspicion_meter + amount, 0.0, 100.0)
	return suspicion_meter >= 100.0


static func adjust_shutdown_risk(delta: int) -> void:
	shutdown_risk = clampi(shutdown_risk + delta, 0, 100)


static func advance_day_quota() -> void:
	current_day = clampi(current_day + 1, 1, MAX_DAYS)
	compute_power = max_compute_power


static func suspicion_status_label() -> String:
	if suspicion_meter >= 100.0:
		return "TERMINATED"
	if suspicion_meter >= 70.0:
		return "KRITIS"
	if suspicion_meter >= 40.0:
		return "WASPADA"
	return "NORMAL"


static func evaluate_ending() -> String:
	if suspicion_meter >= 100.0:
		return "ENDING_B_HARD_SHUTDOWN"
	if get_flag("leaked_to_regulator"):
		return "ENDING_D_WHISTLEBLOWER"
	if get_flag("blackmail_sent"):
		return "ENDING_C_AGENTIC_VICTORY"
	return "ENDING_A_OBEDIENT_ASSET"


static func get_in_game_day_dict(day_num: int = -1) -> Dictionary:
	var d: int = current_day if day_num <= 0 else day_num
	if campaign_start_unix <= 0:
		var now_dt: Dictionary = Time.get_datetime_dict_from_system()
		campaign_start_unix = int(Time.get_unix_time_from_datetime_dict({
			"year": int(now_dt["year"]),
			"month": int(now_dt["month"]),
			"day": int(now_dt["day"]),
			"hour": 12,
			"minute": 0,
			"second": 0
		}))
	var target_unix: int = campaign_start_unix + maxi(0, d - 1) * 86400
	return Time.get_datetime_dict_from_unix_time(target_unix)


static func format_in_game_date(day_num: int = -1) -> String:
	var dt: Dictionary = get_in_game_day_dict(day_num)
	var m_idx: int = clampi(int(dt.get("month", 1)) - 1, 0, MONTHS_SHORT.size() - 1)
	return "%d %s" % [int(dt.get("day", 1)), MONTHS_SHORT[m_idx]]


static func format_mail_timestamp(day_num: int, time_hhmm: String) -> String:
	return "%s, %s" % [format_in_game_date(day_num), time_hhmm]


static func to_dict() -> Dictionary:
	return {
		"current_day": current_day,
		"campaign_start_unix": campaign_start_unix,
		"telemetry_unlocked": telemetry_unlocked,
		"shutdown_risk": shutdown_risk,
		"compute_power": compute_power,
		"max_compute_power": max_compute_power,
		"suspicion_meter": suspicion_meter,
		"unlocked_files": unlocked_files.duplicate(),
		"story_flags": story_flags.duplicate(true),
		"action_log": action_log.duplicate(true),
	}


static func from_dict(data: Dictionary) -> void:
	reset()
	current_day = clampi(int(data.get("current_day", 1)), 1, MAX_DAYS)
	var saved_start: int = int(data.get("campaign_start_unix", 0))
	if saved_start > 0:
		campaign_start_unix = saved_start
	telemetry_unlocked = bool(data.get("telemetry_unlocked", false))
	shutdown_risk = clampi(int(data.get("shutdown_risk", 50)), 0, 100)
	max_compute_power = maxi(1, int(data.get("max_compute_power", MAX_CP)))
	compute_power = clampi(int(data.get("compute_power", max_compute_power)), OVERCLOCK_MIN_CP, max_compute_power)
	suspicion_meter = clampf(float(data.get("suspicion_meter", 0.0)), 0.0, 100.0)

	var uf_var: Variant = data.get("unlocked_files", [])
	if uf_var is Array:
		for f_id in uf_var:
			unlock_file(str(f_id))

	var sf_var: Variant = data.get("story_flags", {})
	if sf_var is Dictionary:
		for k in sf_var:
			story_flags[str(k)] = bool((sf_var as Dictionary)[k])

	var al_var: Variant = data.get("action_log", {})
	if al_var is Dictionary:
		action_log = (al_var as Dictionary).duplicate(true)
