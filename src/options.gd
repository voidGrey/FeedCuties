extends VBoxContainer
## Ana menü ve duraklatma penceresinin ortak ses ve titreşim anahtarları.

const Preferences := preload("res://src/preferences.gd")

@onready var _switches := {"sound": $Sound, "music": $Music, "vibration": $Vibration}


func _ready() -> void:
	for key in _switches:
		_switches[key].toggled.connect(func(on: bool): Preferences.set_enabled(key, on))
	visibility_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	for key in _switches:
		_switches[key].set_pressed_no_signal(Preferences.enabled(key))
