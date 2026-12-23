extends ColorRect
## Kilitlenen bölümdeki son şans çevirmesi. Üç aynı joker çıkarsa bölüm sürer.

## Çıkan joker. Çıkmadıysa veya oyuncu vazgeçtiyse boştur.
signal finished(kind: String)

const State := preload("res://src/core/luck/luck_state.gd")
const Items := preload("res://src/core/luck/luck_items.gd")
const Motion := preload("res://src/motion.gd")
const Cabinet := preload("res://src/luck_cabinet.gd")

var account: Node
var _level := 0
var _kinds := []
var _busy := false
@onready var _cabinet: Cabinet = %Cabinet


func _ready() -> void:
	%Spin.pressed.connect(_spin)
	%Cancel.pressed.connect(leave)
	_cabinet.pulled.connect(_spin)
	_cabinet.scale = Vector2.ONE * 0.82
	Motion.bind_presses(self)


func open(wallet: Node, level: int, kinds: Array) -> void:
	account = wallet
	_level = level
	_kinds = kinds
	_busy = false
	%Text.text = "3 aynı joker gelirse onu hemen kullanırsın.\nHer bölümde bir kez deneyebilirsin."
	%Spin.disabled = false
	%Cancel.disabled = false
	%Cancel.modulate.a = 1.0
	_cabinet.setup(State.WINDOWS, [], Items.Jokers.KINDS)
	_cabinet.mood("calm")
	show()
	Motion.fade_in(self)
	Motion.pop($Card)


func leave() -> void:
	if visible and not _busy:
		hide()
		finished.emit("")


func _spin() -> void:
	if _busy:
		return
	var result: Dictionary = account.rescue(_level, _kinds)
	if result.is_empty():
		%Text.text = "Kaydedemedik. Bir daha dene."
		Feedback.play("deny")
		return
	_busy = true
	%Spin.disabled = true
	%Cancel.disabled = true
	%Cancel.modulate.a = 0.0
	await _cabinet.spin(result.shown, [false, false, false], Items.Jokers.KINDS)
	var won: bool = not result.kind.is_empty()
	_cabinet.mood("happy" if won else "sad")
	if won:
		%Text.text = "%s geldi!\nOyuna devam." % Items.Jokers.TITLES[result.kind]
		Feedback.play("combo")
		Feedback.vibrate(120)
		_cabinet.hop()
		for i in _cabinet.reels.size():
			_cabinet.reels[i].pop(0.4)
			%Effects.burst(_cabinet.reel_center(i) - global_position, [Color("ffcf34"), Color("ff6f91"), Color("59c8f0")], 16)
	else:
		%Text.text = "Bu sefer olmadı.\nBölümü baştan oynayabilirsin."
		Feedback.play("lose")
	await get_tree().create_timer(1.3).timeout
	_busy = false
	hide()
	finished.emit(result.kind)
