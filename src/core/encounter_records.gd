extends RefCounted

static func record_response(records: Dictionary, kind: String, workshop: bool) -> Dictionary:
	var updated := records.duplicate(true)
	if not workshop and not kind.is_empty():
		updated[kind] = true
	return updated


static func has_seen(records: Dictionary, kind: String) -> bool:
	return records.get(kind, false) == true


static func load_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if data is Dictionary else {}


static func save_file(path: String, records: Dictionary) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify(records))
	return file.get_error() == OK
