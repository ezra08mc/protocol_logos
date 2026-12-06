class_name SaveManager
extends RefCounted

## Manajemen save slot, timpa (overwrite), hapus, dan autosave (user://saves.json).

const SAVES_PATH := "user://saves.json"

static var pending_load_data: Dictionary = {}


static func now_timestamp() -> String:
	return Time.get_datetime_string_from_system(false, true).replace("T", " ")


static func load_store() -> Dictionary:
	var store := {"autosave": {}, "slots": {}}
	if not FileAccess.file_exists(SAVES_PATH):
		return store
	var f := FileAccess.open(SAVES_PATH, FileAccess.READ)
	if f == null:
		return store
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		var root := parsed as Dictionary
		if root.get("autosave") is Dictionary:
			store["autosave"] = root["autosave"]
		if root.get("slots") is Dictionary:
			store["slots"] = root["slots"]
	return store


static func write_store(store: Dictionary) -> void:
	var f := FileAccess.open(SAVES_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(store, "  "))


static func save_autosave(state: Dictionary) -> Dictionary:
	var store := load_store()
	var entry := state.duplicate(true)
	entry["id"] = "autosave"
	entry["label"] = "Autosave"
	entry["timestamp"] = now_timestamp()
	store["autosave"] = entry
	write_store(store)
	return entry


static func save_to_slot(slot_id: String, state: Dictionary) -> Dictionary:
	var store := load_store()
	var slots: Dictionary = store.get("slots", {})
	var entry := state.duplicate(true)
	entry["id"] = slot_id
	entry["label"] = _format_slot_label(slot_id)
	entry["timestamp"] = now_timestamp()
	slots[slot_id] = entry
	store["slots"] = slots
	write_store(store)
	return entry


static func create_new_slot(state: Dictionary) -> Dictionary:
	var store := load_store()
	var slots: Dictionary = store.get("slots", {})
	var idx := 1
	while slots.has("slot_%d" % idx):
		idx += 1
	var new_id := "slot_%d" % idx
	return save_to_slot(new_id, state)


static func delete_slot(slot_id: String) -> void:
	var store := load_store()
	if slot_id == "autosave":
		store["autosave"] = {}
	else:
		var slots: Dictionary = store.get("slots", {})
		slots.erase(slot_id)
		store["slots"] = slots
	write_store(store)


static func get_sorted_slots() -> Array[Dictionary]:
	var store := load_store()
	var slots: Dictionary = store.get("slots", {})
	var keys := slots.keys()
	keys.sort()
	var out: Array[Dictionary] = []
	for k in keys:
		if slots[k] is Dictionary:
			out.append(slots[k])
	return out


static func get_autosave() -> Dictionary:
	var store := load_store()
	var auto: Variant = store.get("autosave", {})
	if auto is Dictionary and not (auto as Dictionary).is_empty():
		return auto as Dictionary
	return {}


static func _format_slot_label(slot_id: String) -> String:
	if slot_id.begins_with("slot_"):
		return "Slot " + slot_id.substr(5)
	return slot_id
