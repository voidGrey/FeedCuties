extends Control

const MAIN_SCENE := "res://scenes/main.tscn"
const SETTINGS_PATH := "user://settings.cfg"

@onready var _home: Control = %Home
@onready var _page: Control = %Page
@onready var _title: Label = %Title
@onready var _sound: CheckButton = %Sound
@onready var _music: CheckButton = %Music
@onready var _vibration: CheckButton = %Vibration

var _page_name := ""


func _ready() -> void:
	$Page/Pack.pressed.connect($Purchase.open.bind(LevelDownloads))
	LevelDownloads.changed.connect(_update_balance)
	_update_balance()
	%Play.pressed.connect(_open_game)
	%Shop.pressed.connect(_open_shop)
	%Skills.pressed.connect(_open_skills)
	%Settings.pressed.connect(_open_settings)
	%Back.pressed.connect(_show_home)
	_sound.toggled.connect(_set_sound)
	_music.toggled.connect(_set_music)
	_vibration.toggled.connect(_set_vibration)
	_load_settings()
	_show_home()
	if get_tree().current_scene == self:
		Feedback.start_music()
		LevelDownloads.changed.connect(_update_play)
		LevelDownloads.start()
		LevelDownloads.refresh_settings()
		_update_balance()


func _update_balance() -> void:
	$Home/Gold.text = str(LevelDownloads.gold)
	$Page/Pack.text = "3× Hızlandırma • %d sn\n%d gold  /  Bakiye %d" % [
		LevelDownloads.settings.seconds, LevelDownloads.settings.price, LevelDownloads.gold]


func _update_play() -> void:
	if LevelDownloads.has_current():
		%Play.text = "▶  Bölüm %d" % LevelDownloads.current
	elif LevelDownloads.busy:
		%Play.text = "İndiriliyor…"
	elif LevelDownloads.current == 1:
		%Play.text = "Alıştırma"
	else:
		%Play.text = "Yeniden dene" if LevelDownloads.failed else "Yeni bölüm ara"


func _open_game() -> void:
	var level := LevelDownloads.playable()
	if level.is_empty() and (LevelDownloads.busy or LevelDownloads.current > 1):
		LevelDownloads.sync_levels(true)
		return
	var game := preload(MAIN_SCENE).instantiate()
	if not level.is_empty():
		game.starting_level = level
		game.campaign = LevelDownloads
		game.campaign_number = LevelDownloads.current
	elif not LevelDownloads.busy:
		LevelDownloads.sync_levels(true)
	if get_tree().change_scene_to_node(game) != OK:
		game.queue_free()


func _open_shop() -> void:
	_show_page("Mağaza", "shop")


func _open_skills() -> void:
	_show_page("Yetenekler", "skills")


func _open_settings() -> void:
	_show_page("Ayarlar", "settings")


func _show_page(title: String, page_name: String) -> void:
	_page_name = page_name
	_title.text = title
	_home.hide()
	_page.show()
	%Options.visible = page_name == "settings"
	$Page/Pack.visible = page_name == "shop"


func _show_home() -> void:
	_page_name = ""
	_page.hide()
	_home.show()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_handle_back()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_back()


func _handle_back() -> void:
	if $Purchase.visible:
		$Purchase.hide()
		return
	if not _page_name.is_empty():
		_show_home()
	elif OS.get_name() == "Android":
		get_tree().quit()


func _set_sound(enabled: bool) -> void:
	_set_bus_enabled("SFX", enabled)
	_save_setting("sound", enabled)


func _set_music(enabled: bool) -> void:
	_set_bus_enabled("Music", enabled)
	_save_setting("music", enabled)


func _set_vibration(enabled: bool) -> void:
	_save_setting("vibration", enabled)


func _set_bus_enabled(bus_name: String, enabled: bool) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index >= 0:
		AudioServer.set_bus_mute(index, not enabled)


func _load_settings() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	_sound.set_pressed_no_signal(config.get_value("preferences", "sound", true))
	_music.set_pressed_no_signal(config.get_value("preferences", "music", true))
	_vibration.set_pressed_no_signal(config.get_value("preferences", "vibration", true))
	_set_bus_enabled("SFX", _sound.button_pressed)
	_set_bus_enabled("Music", _music.button_pressed)


func _save_setting(key: String, value: bool) -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value("preferences", key, value)
	config.save(SETTINGS_PATH)
