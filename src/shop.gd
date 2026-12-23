extends VBoxContainer
## Mağazanın giriş ekranı ve hızlandırma reyonu. Süsleme odası kendi sahnesindedir.

## Açık sayfanın başlığı.
signal title_changed(title: String)

const Motion := preload("res://src/motion.gd")
const Purchase := preload("res://src/purchase.gd")
const Looks := preload("res://src/looks.gd")
const TITLES := {"Hub": "Mağaza", "Speed": "Hızlandırma", "Dressing": "Süsleme"}
const HINT := "Gold, bölüm kazandıkça gelir."

var account: Node
var _page := "Hub"


func _ready() -> void:
	%SpeedDoor.pressed.connect(_show_page.bind("Speed"))
	%LooksDoor.pressed.connect(_show_page.bind("Dressing"))
	%Dressing.failed.connect(_report)
	Motion.bind_presses(self)


func open(wallet: Node) -> void:
	if account != wallet:
		account = wallet
		account.changed.connect(_refresh)
	_show_page("Hub")


## Reyondan girişe döner. Zaten girişteyse false verir.
func back() -> bool:
	if _page == "Hub":
		return false
	_show_page("Hub")
	return true


## Zeminin üstünde kalan yazıların rengi.
func tint_text(floor_item: Dictionary) -> void:
	for label: Label in [%Note, %Explain]:
		Looks.tint_text(label, floor_item)


func _show_page(page: String) -> void:
	_page = page
	for child in TITLES:
		get_node("%" + child).visible = child == page
	%Note.text = HINT
	%Note.visible = page != "Dressing"
	if page == "Dressing":
		%Dressing.open(account)
	_refresh()
	title_changed.emit(TITLES[page])
	Motion.fade_in(get_node("%" + page))


func _refresh() -> void:
	var left := ceili(account.seconds)
	var timer := "%02d:%02d" % [floori(left / 60.0), left % 60]
	%SpeedSummary.text = "Kalan sürem %s" % timer
	%TimeLeft.text = timer
	%LooksSummary.text = "Birim, şapka, zemin, kutu ve kutlama"
	_refresh_packs()


func _refresh_packs() -> void:
	var packs: Array[Dictionary] = account.speed_packs()
	while %Packs.get_child_count() < packs.size():
		var tile: Control = %Packs.get_child(0).duplicate(0)
		%Packs.add_child(tile)
	for i in packs.size():
		var tile := %Packs.get_child(i)
		var pack := packs[i]
		tile.get_node("Rows/Time").text = Purchase.duration_text(pack.seconds).replace(" dakika", " dk").replace(" saniye", " sn")
		var button: Button = tile.get_node("Rows/Buy")
		button.text = str(pack.price)
		button.disabled = account.gold < pack.price
		for link in button.pressed.get_connections():
			if link.callable.get_method() == "_buy_pack":
				button.pressed.disconnect(link.callable)
		button.pressed.connect(_buy_pack.bind(pack))
	Motion.bind_presses(%Packs)


func _buy_pack(pack: Dictionary) -> void:
	if account.buy(pack):
		_celebrate(%TimeLeft)
	else:
		_report()


func _celebrate(target: Control) -> void:
	%Note.text = HINT
	Feedback.play("coin")
	Motion.pop(target)


func _report() -> void:
	Feedback.play("deny")
	%Note.text = "Kaydedilemedi. Tekrar dene."
	%Note.show()
