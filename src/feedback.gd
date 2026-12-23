extends Node

## Ses, müzik ve titreşimin tek çıkışı. Sesi ve müziği menü ayarları SFX ve Music
## bus'larından, titreşimi settings.cfg kaydından kapatır.
const SOUNDS := {
	"tap": preload("res://art/audio/tap.wav"),
	"select": preload("res://art/audio/select.wav"),
	"land": preload("res://art/audio/land.wav"),
	"collect": preload("res://art/audio/collect.wav"),
	"deliver": preload("res://art/audio/deliver.wav"),
	"clear": preload("res://art/audio/clear.wav"),
	"deny": preload("res://art/audio/deny.wav"),
	"strike": preload("res://art/audio/strike.wav"),
	"break": preload("res://art/audio/break.wav"),
	"unlock": preload("res://art/audio/unlock.wav"),
	"refill": preload("res://art/audio/refill.wav"),
	"coin": preload("res://art/audio/coin.wav"),
	"reveal": preload("res://art/audio/reveal.wav"),
	"win": preload("res://art/audio/win.wav"),
	"lose": preload("res://art/audio/lose.wav"),
	"lever": preload("res://art/audio/lever.wav"),
	"reel": preload("res://art/audio/reel.wav"),
	"tick": preload("res://art/audio/tick.wav"),
	"combo": preload("res://art/audio/combo.wav"),
	"jackpot": preload("res://art/audio/jackpot.wav"),
	"level": preload("res://art/audio/level.wav"),
	"chest": preload("res://art/audio/chest.wav"),
}
const MUSIC := preload("res://art/audio/music.ogg")
const SETTINGS_PATH := "user://settings.cfg"
const MUSIC_DB := -12.0
## Aynı ses bu aralıktan sık başlamaz. Onlarca arı aynı anda toplayınca gürültü olmasın.
const REPEAT_MS := 45
const DELIVER_REPEAT_MS := 110
## Art arda toplamalarda beş sesli dizide gezinen yarım tonlar.
const MELODY := [0, 2, 4, 7, 9, 12, 9, 7, 4, 2]
const MELODY_RESET_MS := 700

var _voices := AudioStreamPlayer.new()
var _music := AudioStreamPlayer.new()
var _last := {}
var _note := 0
var _duck: Tween


func _ready() -> void:
	# Öğretici oyunu duraklattığında da müzik ve düğme sesleri sürer.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_voices.stream = AudioStreamPolyphonic.new()
	_voices.stream.polyphony = 24
	_voices.bus = "SFX"
	add_child(_voices)
	_voices.play()
	_music.stream = MUSIC
	_music.volume_db = MUSIC_DB
	_music.bus = "Music"
	add_child(_music)
	get_tree().node_added.connect(_watch_button)


## Menü ve oyun çağırır. Bölüm atölyesi çağırmadığı için sessiz kalır.
func start_music() -> void:
	if not _music.playing:
		_music.play()


## Çalındıysa true döner. Çok sık yinelenen istek atlanır.
func play(sound: String, pitch := 1.0) -> bool:
	var now := Time.get_ticks_msec()
	if _last.has(sound) and now - _last[sound] < (DELIVER_REPEAT_MS if sound == "deliver" else REPEAT_MS):
		return false
	_last[sound] = now
	var voices := _voices.get_stream_playback() as AudioStreamPlaybackPolyphonic
	if voices:
		voices.play_stream(SOUNDS[sound], 0.0, 0.0, pitch)
	return true


func play_collect() -> void:
	if Time.get_ticks_msec() - int(_last.get("collect", 0)) > MELODY_RESET_MS:
		_note = 0
	if play("collect", 2.0 ** (MELODY[_note] / 12.0)):
		_note = (_note + 1) % MELODY.size()


## Sonuç müziği duyulsun diye fon müziğini kısa süre kısar.
func duck_music(seconds: float) -> void:
	if _duck:
		_duck.kill()
	_duck = create_tween()
	_duck.tween_property(_music, "volume_db", MUSIC_DB - 14.0, 0.15)
	_duck.tween_interval(seconds)
	_duck.tween_property(_music, "volume_db", MUSIC_DB, 0.8)


func vibrate(milliseconds: int) -> void:
	if can_vibrate():
		Input.vibrate_handheld(milliseconds)


func can_vibrate() -> bool:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	return config.get_value("preferences", "vibration", true)


func _watch_button(node: Node) -> void:
	# Ağaca yeniden giren düğme zaten bağlıdır.
	if node is BaseButton and not node.pressed.is_connected(_on_button_pressed):
		node.pressed.connect(_on_button_pressed)


func _on_button_pressed() -> void:
	if _music.playing:
		play("tap")
