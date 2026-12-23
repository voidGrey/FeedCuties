extends VBoxContainer
## Süsleme odası. Bütün eşyalar birlikte denenir, satın alınan hemen kullanılır.

## Kayıt yazılamadı.
signal failed

const Motion := preload("res://src/motion.gd")
const Looks := preload("res://src/looks.gd")
const Bee := preload("res://src/bee.gd")
const Effects := preload("res://src/effects.gd")
const PARTY_COLORS := [Color("ff6f91"), Color("ffcf34"), Color("59c8f0"), Color("7cc95f"), Color("8364ce")]
const NO_HAT: Dictionary = Looks.ITEMS.hat.no_hat
## Önizleme alanının kısa kenarına göre birimin ve kutuların boyu.
const UNIT_SHARE := 0.019
const BOX_SHARE := 0.24
const BOX_COLORS := [Color("ff8f6b"), Color("6fc3ee"), Color("fff9ee")]

var account: Node
var _kind := "unit"
## Türe göre önizlemede görünen eşya.
var _tried := {}
var _unit := Bee.new()
var _boxes: Array[Sprite2D] = []
var _effects := Effects.new()
var _time := 0.0


func _ready() -> void:
	for color in BOX_COLORS:
		var box := _box(Looks.ITEMS.box.cube, color)
		_boxes.append(box)
		%Stage.add_child(box)
	%Stage.add_child(_unit)
	%Stage.add_child(_effects)
	for kind in Looks.KINDS:
		%Kinds.get_node(kind.capitalize()).pressed.connect(_choose_kind.bind(kind))
	%Buy.pressed.connect(_buy)


func open(wallet: Node) -> void:
	account = wallet
	_tried = account.looks.worn.duplicate()
	_choose_kind("unit")


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	var area: Vector2 = %Stage.size
	var side := minf(area.x, area.y)
	_unit.scale = Vector2.ONE * side * UNIT_SHARE
	_unit.position = area * Vector2(0.5, 0.42) + Vector2(0, sin(_time * 2.4) * 6)
	_unit.pose(Vector2.ZERO, _time * 90, Color.TRANSPARENT)
	for i in _boxes.size():
		_boxes[i].scale = Vector2.ONE * side * BOX_SHARE / _boxes[i].texture.get_width()
		_boxes[i].position = Vector2(area.x / 2 + (i - 1) * side * BOX_SHARE * 1.15, area.y - side * BOX_SHARE * 0.68)


# Oyundaki kutunun küçük örneği.
func _box(item: Dictionary, color: Color) -> Sprite2D:
	var box := Sprite2D.new()
	box.self_modulate = color
	box.add_child(Sprite2D.new())
	_dress_box(box, item)
	return box


func _dress_box(box: Sprite2D, item: Dictionary) -> void:
	box.texture = item.art
	box.get_child(0).texture = item.top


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
	var item: Dictionary = Looks.ITEMS[_kind][id]
	var pin := picture.get_node("Pin")
	match _kind:
		"unit", "hat":
			var unit := Bee.new()
			if _kind == "unit":
				unit.dress(item, NO_HAT)
			else:
				unit.dress(Looks.ITEMS.unit[_tried.unit], item)
			unit.scale = Vector2.ONE * 1.9
			unit.position = Vector2(44, 36)
			unit.pose(Vector2.ZERO, 0, Color.TRANSPARENT)
			pin.add_child(unit)
		"box":
			var box := _box(item, BOX_COLORS[1])
			box.scale = Vector2.ONE * 54 / item.art.get_width()
			box.position = Vector2(44, 30)
			pin.add_child(box)
		"floor":
			picture.texture = item.art
		"party":
			picture.texture = item.art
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
	%Kinds.get_node(_kind.capitalize()).button_pressed = true
	_unit.dress(Looks.ITEMS.unit[_tried.unit], Looks.ITEMS.hat[_tried.hat])
	for box in _boxes:
		_dress_box(box, Looks.ITEMS.box[_tried.box])
	%Floor.texture = Looks.ITEMS.floor[_tried.floor].art
	var trying := false
	for kind in Looks.KINDS:
		trying = trying or not Looks.owns(account.looks, kind, _tried[kind])
	%Trying.visible = trying
	for id in Looks.ITEMS[_kind]:
		_refresh_tile(id)
	var prize := Looks.is_prize(_kind, _tried[_kind])
	var price: int = 0 if prize else Looks.ITEMS[_kind][_tried[_kind]].price
	var owned := Looks.owns(account.looks, _kind, _tried[_kind])
	%Buy.disabled = owned or prize or account.gold < price
	%Buy.text = "Kullanımda" if owned else ("Şans makinesinden çıkar" if prize else "Satın al  •  %d" % price)
	%Buy.icon = null if owned or prize else preload("res://art/menu/coin.svg")


func _refresh_tile(id: String) -> void:
	var tile := %Items.get_node(id)
	var owned := Looks.owns(account.looks, _kind, id)
	tile.get_node("Chosen").visible = _tried[_kind] == id
	var prize := Looks.is_prize(_kind, id)
	tile.get_node("Rows/State/Coin").visible = not owned and not prize
	var text := "Makineden" if prize else str(Looks.ITEMS[_kind][id].price)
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
