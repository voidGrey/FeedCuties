extends Node

signal changed

const Codec := preload("res://src/core/level_json.gd")
const Server := preload("res://src/supabase.gd")
const PACK := 100
const LEAD := 10
const LIMIT := 5242880

var directory := "user://published"
var current := 1
var busy := false
var failed := false
var started := false
var _checked := {}
var _http := HTTPRequest.new()


func _ready() -> void:
	_http.timeout = 15
	_http.body_size_limit = LIMIT
	_http.max_redirects = 0
	_http.use_threads = true
	add_child(_http)


func start() -> void:
	if not started:
		started = true
		var path := directory + "/progress"
		if FileAccess.file_exists(path):
			current = maxi(1, FileAccess.get_file_as_string(path).to_int())
	sync_levels()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and started and failed:
		sync_levels()


func _store(path: String, text: String) -> bool:
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		return false
	var temp := path + ".part"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null or not file.store_string(text):
		return false
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	return ok and DirAccess.rename_absolute(temp, path) == OK


func complete(n: int) -> bool:
	if n != current or not _store(directory + "/progress", str(n + 1)):
		return false
	current += 1
	changed.emit()
	sync_levels()
	return true


func _path(n: int) -> String:
	return directory + "/%d.json" % n


func _read(n: int) -> Dictionary:
	if not FileAccess.file_exists(_path(n)):
		return {}
	return Codec.decode(JSON.parse_string(FileAccess.get_file_as_string(_path(n))))


func playable() -> Dictionary:
	var doc := _read(current)
	return {} if doc.is_empty() else Codec.to_level(doc)


func has_current() -> bool:
	return FileAccess.file_exists(_path(current))


func _fetch(path: String) -> Variant:
	if _http.request(Server.HOST + path, ["apikey: " + Server.KEY]) != OK:
		return null
	var reply: Array = await _http.request_completed
	if reply[0] != HTTPRequest.RESULT_SUCCESS or reply[1] != 200:
		return null
	var parser := JSON.new()
	if parser.parse(reply[3].get_string_from_utf8()) != OK:
		return null
	return parser.data


static func packs(n: int) -> Array:
	var first := n - (n - 1) % PACK
	var result := [first]
	if n >= first + PACK - LEAD - 1:
		result.append(first + PACK)
	return result


func sync_levels(force := false) -> void:
	if busy:
		return
	busy = true
	failed = false
	changed.emit()
	var attempted := {}
	while true:
		var first := 0
		for candidate in packs(current):
			if not attempted.has(candidate) and (force or not _checked.has(candidate)):
				first = candidate
				break
		if first == 0:
			break
		attempted[first] = true
		if await _download_pack(first):
			_checked[first] = true
		else:
			_checked.erase(first)
			failed = true
	busy = false
	changed.emit()


func _download_pack(first: int) -> bool:
	var low := maxi(current, first)
	var high := first + PACK - 1
	var page: Variant = await _fetch("/rest/v1/fc_levels?select=n,revision,path&published=eq.true&n=gte.%d&n=lte.%d&order=n&limit=100" % [low, high])
	if not page is Array or page.size() > PACK:
		return false
	var available := {}
	for row in page:
		if not row is Dictionary or not Codec._integer(row.get("n"), low, high) or not Codec._integer(row.get("revision"), 1, 2147483647):
			return false
		var path: Variant = row.get("path")
		if not path is String or path.length() != 37 or not path.ends_with(".json") or not path.left(32).is_valid_hex_number(false):
			return false
		available[int(row.n)] = row
	# Yalnızca geçerli katalog yanıtı yayından kaldırılan bölümleri geçersiz kılar.
	for n in range(low, high + 1):
		if not available.has(n) and FileAccess.file_exists(_path(n)):
			if DirAccess.remove_absolute(_path(n)) != OK:
				return false
	var ok := true
	for n in available:
		var row: Dictionary = available[n]
		if FileAccess.file_exists(_path(n)):
			await get_tree().process_frame
		var old := _read(n)
		if old.get("_revision", 0) >= row.revision:
			continue
		var raw: Variant = await _fetch("/storage/v1/object/authenticated/fc-levels/" + row.path)
		if raw == null:
			return false
		var doc := Codec.decode(raw)
		if doc.is_empty():
			ok = false
			continue
		doc._revision = int(row.revision)
		if not _store(_path(n), JSON.stringify(doc)):
			return false
		if n == current:
			changed.emit()
	return ok
