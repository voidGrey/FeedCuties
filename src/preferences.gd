extends RefCounted

const PATH := "user://settings.cfg"
const SECTION := "preferences"
const BUSES := {"sound": "SFX", "music": "Music"}


static func enabled(key: String) -> bool:
	var config := ConfigFile.new()
	config.load(PATH)
	return config.get_value(SECTION, key, true)


static func set_enabled(key: String, value: bool) -> void:
	var config := ConfigFile.new()
	config.load(PATH)
	config.set_value(SECTION, key, value)
	config.save(PATH)
	_apply(key, value)


## Kayıtlı ses tercihlerini açılışta bus'lara uygular.
static func apply() -> void:
	for key in BUSES:
		_apply(key, enabled(key))


static func _apply(key: String, value: bool) -> void:
	var index := AudioServer.get_bus_index(BUSES.get(key, ""))
	if index >= 0:
		AudioServer.set_bus_mute(index, not value)
