extends ColorRect

signal bought

const Campaign := preload("res://src/level_downloads.gd")
var account: Campaign
var offer := {}
@onready var rows := $Card/Rows


func _ready() -> void:
	rows.get_node("Buy").pressed.connect(_confirm)
	rows.get_node("Cancel").pressed.connect(hide)


func open(wallet: Node) -> void:
	account = wallet
	offer = account.settings.duplicate()
	rows.get_node("Details").text = "%d saniye • %d gold\nBakiye  %d gold" % [offer.seconds, offer.price, account.gold]
	rows.get_node("Buy").disabled = false
	show()
	rows.get_node("Cancel").grab_focus()


func _confirm() -> void:
	if not visible or offer.is_empty():
		return
	var accepted := offer
	offer = {}
	rows.get_node("Buy").disabled = true
	if account.buy(accepted):
		hide()
		bought.emit()
	elif account.settings != accepted:
		rows.get_node("Details").text = "Paket değişti. Mağazayı tekrar aç."
	elif account.gold < accepted.price:
		rows.get_node("Details").text = "Yetersiz gold. Bakiye  %d gold" % account.gold
	else:
		rows.get_node("Details").text = "Kaydedilemedi. Tekrar dene."
