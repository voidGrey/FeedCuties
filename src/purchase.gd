extends ColorRect

signal bought
## Envanterdeki veya az önce satın alınan joker kullanılabilir.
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


## Envanterde varsa satın almadan kullanma onayı ister.
func open_joker(wallet: Node, kind: String, price: int, effect: String) -> void:
	_present(wallet, {"price": price}, kind, Jokers.TITLES[kind], effect)
	if wallet.jokers.get(kind, 0) > 0:
		rows.get_node("Details").text = "%s\nElinde  ×%d" % [effect, wallet.jokers[kind]]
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
	var ready: bool
	if _joker.is_empty():
		ready = account.buy(accepted)
	else:
		ready = account.jokers.get(_joker, 0) > 0 or account.buy_joker(_joker, accepted.price)
	if ready:
		hide()
		if not _joker.is_empty():
			joker_confirmed.emit(_joker)
		else:
			bought.emit()
	elif _joker.is_empty() and account.settings != accepted:
		rows.get_node("Details").text = "Paket değişti. Mağazayı tekrar aç."
	elif account.gold < accepted.price:
		rows.get_node("Details").text = "Yetersiz gold. Bakiye  %d gold" % account.gold
	else:
		rows.get_node("Details").text = "Kaydedilemedi. Tekrar dene."
