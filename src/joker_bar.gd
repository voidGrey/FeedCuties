extends HBoxContainer

## Dört jokerin düğmeleri. Alt şerit ve kilitlenme penceresi aynı sırayı kullanır.
signal chosen(kind: String)

const Jokers := preload("res://src/core/jokers.gd")
const ICONS := {
	"slot": preload("res://art/jokers/slot.svg"),
	"pick": preload("res://art/jokers/pick.svg"),
	"bomb": preload("res://art/jokers/bomb.svg"),
	"color": preload("res://art/jokers/color.svg"),
}
const COIN := preload("res://art/menu/coin.svg")


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	for kind in Jokers.KINDS:
		var button := Button.new()
		button.name = kind.capitalize()
		button.theme_type_variation = &"TileButton"
		button.custom_minimum_size = Vector2(60, 54)
		button.focus_mode = Control.FOCUS_NONE
		button.tooltip_text = Jokers.TITLES[kind]
		button.pressed.connect(chosen.emit.bind(kind))
		add_child(button)
		var icon := TextureRect.new()
		icon.texture = ICONS[kind]
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = MOUSE_FILTER_IGNORE
		icon.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		icon.offset_top = 4
		icon.offset_bottom = -19
		button.add_child(icon)
		var row := HBoxContainer.new()
		row.name = "Row"
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.mouse_filter = MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 2)
		row.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
		row.offset_top = -20
		row.offset_bottom = -3
		button.add_child(row)
		var coin := TextureRect.new()
		coin.name = "Coin"
		coin.texture = COIN
		coin.custom_minimum_size = Vector2(13, 13)
		coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		coin.mouse_filter = MOUSE_FILTER_IGNORE
		row.add_child(coin)
		var amount := Label.new()
		amount.name = "Amount"
		amount.add_theme_font_size_override("font_size", 13)
		row.add_child(amount)


## Envanterde varsa adedi, yoksa fiyatı yazar.
func present(stock: Dictionary, settings: Resource, usable: Dictionary) -> void:
	for kind in Jokers.KINDS:
		var button: Button = get_node(kind.capitalize())
		var count: int = stock.get(kind, 0)
		button.get_node("Row/Coin").visible = count == 0
		button.get_node("Row/Amount").text = "×%d" % count if count > 0 else str(settings.joker_price(kind))
		button.disabled = not usable.get(kind, false)
		button.modulate.a = 0.45 if button.disabled else 1.0
