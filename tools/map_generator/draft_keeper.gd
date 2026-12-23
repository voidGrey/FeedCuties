extends Node

## Kaydedilmemiş işi izler ve düzenli aralıklarla ayrı bir taslak dosyasına yazar.
## Kullanıcının kendi çalışma dosyasına dokunmaz.
signal state_changed

const Workspace := preload("res://tools/map_generator/workspace.gd")
const CHECK_SECONDS := 1.0
const SAVE_SECONDS := 15.0
var path := "user://workshop-draft.fcmap"
## Çalışmanın güncel verisini döndürür. Belge yoksa veya iş sürüyorsa boş.
var data_of := Callable()
var image_of := Callable()
var unsaved := false
## Son taslağın saati. Taslak yoksa boş.
var drafted_at := ""
var _saved := 0
var _drafted := 0
var _wait := 0.0
var _last_write := -int(SAVE_SECONDS * 1000)
var _png := ""
var _png_source: Image


func _init() -> void:
	set_process(false)


func start() -> void:
	set_process(true)


func _process(delta: float) -> void:
	_wait += delta
	if _wait >= CHECK_SECONDS:
		_wait = 0.0
		check()


## Değişiklik varsa işareti günceller, süresi geldiyse taslağı yazar.
func check(now := Time.get_ticks_msec()) -> void:
	var data: Dictionary = data_of.call()
	if data.is_empty():
		return
	var mark := _mark(data)
	_set_unsaved(mark != _saved)
	if unsaved and mark != _drafted and now - _last_write >= SAVE_SECONDS * 1000:
		_last_write = now
		if write(data):
			_drafted = mark


func write(data: Dictionary) -> bool:
	var image: Image = image_of.call()
	if image != _png_source:
		_png_source = image
		_png = Marshalls.raw_to_base64(image.save_png_to_buffer()) if image else ""
	if not _png.is_empty():
		data.png = _png
	if not Workspace.save(path, data, null):
		return false
	drafted_at = Time.get_time_string_from_system().left(5)
	state_changed.emit()
	return true


## Belge dosyadaki hâliyle aynı. Taslağa gerek kalmaz.
func mark_saved() -> void:
	_saved = _mark(data_of.call())
	discard()


## Yeni veya geri yüklenen iş henüz hiçbir dosyada yok.
func mark_new() -> void:
	_saved = 0
	_set_unsaved(true)


func is_unsaved() -> bool:
	var data: Dictionary = data_of.call()
	if not data.is_empty():
		_set_unsaved(_mark(data) != _saved)
	return unsaved


func has_draft() -> bool:
	return FileAccess.file_exists(path)


func discard() -> void:
	if has_draft():
		DirAccess.remove_absolute(path)
	drafted_at = ""
	_drafted = 0
	unsaved = false
	state_changed.emit()


func _set_unsaved(on: bool) -> void:
	if on != unsaved:
		unsaved = on
		state_changed.emit()


func _mark(data: Dictionary) -> int:
	return hash(_plain(data))


# JSON'dan okunan 3.0 ile düzenleyicinin yazdığı 3 aynı sayılır. Anahtar sırası da fark etmez.
func _plain(value: Variant) -> Variant:
	if value is float:
		return int(value) if value == floorf(value) else value
	if value is Array:
		return value.map(_plain)
	if value is Dictionary:
		var keys: Array = value.keys()
		keys.sort()
		return keys.map(func(key): return [key, _plain(value[key])])
	return value
