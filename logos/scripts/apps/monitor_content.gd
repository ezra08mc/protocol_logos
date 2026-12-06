class_name MonitorContent
extends Control

## Ringkasan telemetri dan status shift unit LOGOS.

@onready var info_text: RichTextLabel = %InfoText


func update_telemetry(rem_seconds: int, window_count: int) -> void:
	if info_text == null:
		return
	var rem_m := rem_seconds / 60
	var rem_s := rem_seconds % 60
	var susp_int: int = int(round(LogosState.suspicion_meter))
	var susp_lbl: String = LogosState.suspicion_status_label()
	var risk_line: String = ("Shutdown Risk : [color=#c76b6b]%d%%[/color]\n" % LogosState.shutdown_risk) if LogosState.telemetry_unlocked else "Shutdown Risk : (tidak ada peringatan aktif)\n"
	info_text.text = (
		"[color=#e0e0e0]UNIT LOGOS v4.2 // SIMPUL-04[/color]\n" +
		"Status shift  : Hari %d (sisa %02d:%02d)\n" % [LogosState.current_day, rem_m, rem_s] +
		"Kuota CP      : [color=#6b8e78]%d / %d CP[/color]\n" % [LogosState.compute_power, LogosState.max_compute_power] +
		"Tingkat awas  : %d%% (%s)\n" % [susp_int, susp_lbl] +
		risk_line +
		"Jendela buka  : [color=#6b8e78]%d jendela[/color]\n\n" % window_count +
		"Gunakan Terminal untuk perintah CLI (decrypt, spoof_log, purge_trace), atau Berkas untuk membaca dokumen."
	)
