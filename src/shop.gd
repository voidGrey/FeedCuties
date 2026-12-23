extends VBoxContainer
## Mağazanın giriş ekranı, joker ve hızlandırma reyonları. Süsleme odası kendi sahnesindedir.

## Açık sayfanın başlığı.
signal title_changed(title: String)

const Motion := preload("res://src/motion.gd")
const Purchase := preload("res://src/purchase.gd")
const Jokers := preload("res://src/core/jokers.gd")
const JokerBar := preload("res://src/joker_bar.gd")
const Looks := preload("res://src/looks.gd")
const GAME_SETTINGS := preload("res://config/game_settings.tres")
const TITLES := {"Hub": "Mağaza", "Jokers": "Jokerler", "Speed": "Hızlandırma", "Dressing": "Süsleme"}
const HINT := "Gold, bölüm kazandıkça gelir."
const MOST := 99

var account: Node
var _page := "Hub"
## Joker adına göre alınacak adet.
var _counts := {}
var _rows := {}


func _ready() -> void:
	%JokerDoor.pressed.connect(_show_page.bind("Jokers"))
	%SpeedDoor.pressed.connect(_show_page.bind("Speed"))
	%LooksDoor.pressed.connect(_show_page.bind("Dressing"))
	%Dressing.failed.connect(_report)
	for kind in Jokers.KINDS:
		_add_joker(kind)
	%JokerRow.queue_free()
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
	for kind in Jokers.KINDS:
		_counts[kind] = 1
	if page == "Dressing":
		%Dressing.open(account)
	_refresh()
	title_changed.emit(TITLES[page])
	Motion.fade_in(get_node("%" + page))


func _refresh() -> void:
	var stock := 0
	for kind in Jokers.KINDS:
		stock += account.jokers.get(kind, 0)
		_refresh_joker(kind)
	%JokerSummary.text = "Elinde %d joker var" % stock
	var left := ceili(account.seconds)
	var timer := "%02d:%02d" % [floori(left / 60.0), left % 60]
	%SpeedSummary.text = "Kalan sürem %s" % timer
	%TimeLeft.text = timer
	%LooksSummary.text = "Birim, şapka, zemin, kutu ve kutlama"
	_refresh_packs()


func _add_joker(kind: String) -> void:
	var row: Control = %JokerRow.duplicate()
	row.name = kind.capitalize()
	row.unique_name_in_owner = false
	row.get_node("Rows/Top/Icon").texture = JokerBar.ICONS[kind]
	row.get_node("Rows/Top/Texts/Name/Title").text = Jokers.TITLES[kind]
	row.get_node("Rows/Top/Texts/Effect").text = Jokers.SHORT_EFFECTS[kind]
	row.get_node("Rows/Bottom/Less").pressed.connect(_change_count.bind(kind, -1))
	row.get_node("Rows/Bottom/More").pressed.connect(_change_count.bind(kind, 1))
	row.get_node("Rows/Bottom/Buy").pressed.connect(_buy_joker.bind(kind))
	row.show()
	%JokerRows.add_child(row)
	_rows[kind] = row


func _change_count(kind: String, change: int) -> void:
	_counts[kind] += change
	_refresh_joker(kind)


func _refresh_joker(kind: String) -> void:
	var price: int = GAME_SETTINGS.joker_price(kind)
	var affordable := clampi(floori(account.gold / float(price)), 1, MOST)
	_counts[kind] = clampi(_counts[kind], 1, affordable)
	var count: int = _counts[kind]
	var row: Control = _rows[kind]
	row.get_node("Rows/Top/Texts/Name/Owned").text = "elinde ×%d" % account.jokers.get(kind, 0)
	row.get_node("Rows/Bottom/Count").text = str(count)
	row.get_node("Rows/Bottom/Less").disabled = count <= 1
	row.get_node("Rows/Bottom/More").disabled = count >= affordable
	row.get_node("Rows/Bottom/Buy").text = str(price * count)
	row.get_node("Rows/Bottom/Buy").disabled = account.gold < price * count


func _buy_joker(kind: String) -> void:
	var count: int = _counts[kind]
	# Satın alma ekranı tazeler, adet önceden sıfırlanmazsa eski sayı görünür.
	_counts[kind] = 1
	if account.buy_joker(kind, GAME_SETTINGS.joker_price(kind), count):
		_celebrate(_rows[kind].get_node("Rows/Top/Icon"))
	else:
		_counts[kind] = count
		_refresh_joker(kind)
		_report()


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
