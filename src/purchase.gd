extends ColorRect

signal bought
signal slot_bought

const Motion := preload("res://src/motion.gd")
const Campaign := preload("res://src/level_downloads.gd")
var account: Campaign
var offer := {}
var _slot := false
@onready var rows := $Card/Rows


func _ready() -> void:
	rows.get_node("Buy").pressed.connect(_confirm)
	rows.get_node("Cancel").pressed.connect(hide)
	Motion.bind_presses(self)


static func duration_text(seconds: int) -> String:
	return "%d dakika" % (seconds / 60) if seconds % 60 == 0 else "%d saniye" % seconds


func open(wallet: Node) -> void:
	_present(wallet, wallet.settings.duplicate(), false, "3× Hızlandırma", duration_text(wallet.settings.seconds))


func open_slot(wallet: Node, price: int, needed: int) -> void:
	var effect := "Bu bölüm için 1 slot"
	if needed > 1:
		effect = "Öndeki bağlı kutular için %d slot gerekir\n1 slot" % needed
	_present(wallet, {"price": price}, true, "Ek slot", effect)


func _present(wallet: Node, item: Dictionary, slot: bool, title: String, effect: String) -> void:
	account = wallet
	offer = item
	_slot = slot
	rows.get_node("Title").text = title
	rows.get_node("Details").text = "%s • %d gold\nBakiye  %d gold" % [effect, offer.price, account.gold]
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
	if account.spend(accepted.price) if _slot else account.buy(accepted):
		hide()
		if _slot:
			slot_bought.emit()
		else:
			bought.emit()
	elif not _slot and account.settings != accepted:
		rows.get_node("Details").text = "Paket değişti. Mağazayı tekrar aç."
	elif account.gold < accepted.price:
		rows.get_node("Details").text = "Yetersiz gold. Bakiye  %d gold" % account.gold
	else:
		rows.get_node("Details").text = "Kaydedilemedi. Tekrar dene."
