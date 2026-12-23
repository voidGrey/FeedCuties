extends VBoxContainer
## Süsleme odası. Kostüm, zemin ve kutlama birlikte denenir, satın alınan hemen kullanılır.

## Kayıt yazılamadı.
signal failed

const Motion := preload("res://src/motion.gd")
const Looks := preload("res://src/looks.gd")
const Bee := preload("res://src/bee.gd")
const Effects := preload("res://src/effects.gd")
const PARTY_COLORS := [Color("ff6f91"), Color("ffcf34"), Color("59c8f0"), Color("7cc95f"), Color("8364ce")]
## Arının çizim alanı 22 birimdir. Önizlemede bu kadar büyütülür.
const BEE_SHARE := 0.021

var account: Node
var _kind := "bee"
## Türe göre önizlemede görünen eşya.
var _tried := {}
var _bee := Bee.new()
var _effects := Effects.new()
var _time := 0.0


func _ready() -> void:
	%Stage.add_child(_bee)
	%Stage.add_child(_effects)
	for kind in Looks.KINDS:
		%Kinds.get_node(kind.capitalize()).pressed.connect(_choose_kind.bind(kind))
	%Buy.pressed.connect(_buy)


func open(wallet: Node) -> void:
	account = wallet
	_tried = account.looks.worn.duplicate()
	_choose_kind("bee")


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	var area: Vector2 = %Stage.size
	_bee.scale = Vector2.ONE * minf(area.x, area.y) * BEE_SHARE
	_bee.position = area * Vector2(0.5, 0.56) + Vector2(0, sin(_time * 2.4) * 6)
	_bee.pose(Vector2.ZERO, _time * 90, Color.TRANSPARENT)


func _choose_kind(kind: String) -> void:
	_kind = kind
	for tile in %Items.get_children():
		tile.free()
	for id in Looks.ITEMS[kind]:
		_add_tile(id)
	Motion.bind_presses(%Items)
	_refresh()
	_show_chosen()
	if kind == "party":
		_throw_party()


func _add_tile(id: String) -> void:
	var tile: Button = %Tile.duplicate()
	tile.name = id
	tile.unique_name_in_owner = false
	tile.get_node("Rows/Title").text = Looks.ITEMS[_kind][id].title
	var picture: TextureRect = tile.get_node("Rows/Picture")
	var art: Texture2D = Looks.ITEMS[_kind][id].art
	if _kind == "bee":
		var bee := Bee.new()
		bee.costume = art
		bee.scale = Vector2.ONE * 1.9
		bee.position = Vector2(picture.custom_minimum_size.y * 0.72, 36)
		bee.pose(Vector2.ZERO, 0, Color.TRANSPARENT)
		picture.get_node("Pin").add_child(bee)
	else:
		picture.texture = art
		if _kind == "party":
			picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			picture.self_modulate = PARTY_COLORS[Looks.ITEMS.party.keys().find(id)]
	tile.pressed.connect(_try.bind(id))
	tile.show()
	%Items.add_child(tile)


func _try(id: String) -> void:
	_tried[_kind] = id
	if Looks.owns(account.looks, _kind, id) and account.looks.worn[_kind] != id and not account.wear(_kind, id):
		failed.emit()
	_refresh()
	Motion.pop(%Items.get_node(id))
	%Shelf.ensure_control_visible(%Items.get_node(id))
	if _kind == "party":
		_throw_party()


func _buy() -> void:
	if account.buy_look(_kind, _tried[_kind]):
		Feedback.play("coin")
		_throw_party()
	else:
		failed.emit()
	_refresh()


func _refresh() -> void:
	for kind in Looks.KINDS:
		var tab: Button = %Kinds.get_node(kind.capitalize())
		tab.theme_type_variation = &"PurpleButton" if kind == _kind else &"TileButton"
	_bee.costume = Looks.ITEMS.bee[_tried.bee].art
	%Floor.texture = Looks.ITEMS.floor[_tried.floor].art
	var trying := false
	for kind in Looks.KINDS:
		trying = trying or not Looks.owns(account.looks, kind, _tried[kind])
	%Trying.visible = trying
	for id in Looks.ITEMS[_kind]:
		_refresh_tile(id)
	var price: int = Looks.ITEMS[_kind][_tried[_kind]].price
	var owned := Looks.owns(account.looks, _kind, _tried[_kind])
	%Buy.disabled = owned or account.gold < price
	%Buy.text = "Kullanımda" if owned else "Satın al  •  %d" % price
	%Buy.icon = null if owned else preload("res://art/menu/coin.svg")


func _refresh_tile(id: String) -> void:
	var tile := %Items.get_node(id)
	var owned := Looks.owns(account.looks, _kind, id)
	tile.get_node("Chosen").visible = _tried[_kind] == id
	tile.get_node("Rows/State/Coin").visible = not owned
	var text := str(Looks.ITEMS[_kind][id].price)
	if owned:
		text = "Kullanımda" if account.looks.worn[_kind] == id else "Sende var"
	tile.get_node("Rows/State/Text").text = text


# Yeni eklenen karoların yeri bir kare sonra belli olur.
func _show_chosen() -> void:
	await get_tree().process_frame
	%Shelf.ensure_control_visible(%Items.get_node(_tried[_kind]))


func _throw_party() -> void:
	# Oda yeni açıldıysa sahnenin boyu bir kare sonra belli olur.
	await get_tree().process_frame
	_effects.clear()
	var area: Vector2 = %Stage.size
	for side in [0.12, 0.88]:
		_effects.confetti(area * Vector2(side, 0.95), PARTY_COLORS, 0.5 - side, Looks.ITEMS.party[_tried.party].art)
