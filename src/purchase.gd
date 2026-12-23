extends ColorRect

signal bought
## Oyuncu elindeki jokeri kullanmayı onayladı.
signal joker_confirmed(kind: String)

const Motion := preload("res://src/motion.gd")
const Jokers := preload("res://src/core/jokers.gd")
const Campaign := preload("res://src/level_downloads.gd")
var account: Campaign
var offer := {}
var _joker := ""
@onready var rows := $Card/Rows


func _ready() -> void:
	rows.get_node("Buy").pressed.connect(_confirm)
	rows.get_node("Cancel").pressed.connect(hide)
	Motion.bind_presses(self)


static func duration_text(seconds: int) -> String:
	return "%d dakika" % (seconds / 60) if seconds % 60 == 0 else "%d saniye" % seconds


func open(wallet: Node) -> void:
	_present(wallet, wallet.settings.duplicate(), "", "3× Hızlandırma", duration_text(wallet.settings.seconds))


## Elindeki jokeri kullanmadan önce onay ister.
func open_joker(wallet: Node, kind: String, effect: String) -> void:
	_present(wallet, {"price": 0}, kind, Jokers.TITLES[kind], effect)
	rows.get_node("Details").text = "%s\nElinde  ×%d" % [effect, wallet.jokers.get(kind, 0)]
	rows.get_node("Buy").text = "Kullan"


func _present(wallet: Node, item: Dictionary, joker: String, title: String, effect: String) -> void:
	account = wallet
	offer = item
	_joker = joker
	rows.get_node("Title").text = title
	rows.get_node("Details").text = "%s • %d gold\nBakiye  %d gold" % [effect, offer.price, account.gold]
	rows.get_node("Buy").text = "Satın al"
	rows.get_node("Buy").disabled = false
	show()
	Motion.fade_in(self)
	Motion.pop($Card)
	rows.get_node("Cancel").grab_focus(true)


func _confirm() -> void:
	if not visible or offer.is_empty():
		return
	var accepted := offer
	offer = {}
	rows.get_node("Buy").disabled = true
	if account.buy(accepted) if _joker.is_empty() else account.jokers.get(_joker, 0) > 0:
		hide()
		if not _joker.is_empty():
			joker_confirmed.emit(_joker)
		else:
			bought.emit()
	elif account.settings != accepted:
		rows.get_node("Details").text = "Paket değişti. Mağazayı tekrar aç."
	elif account.gold < accepted.price:
		rows.get_node("Details").text = "Yetersiz gold. Bakiye  %d gold" % account.gold
	else:
		rows.get_node("Details").text = "Kaydedilemedi. Tekrar dene."
