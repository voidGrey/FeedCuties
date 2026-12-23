extends RefCounted
## Şans makinesindeki kimliklerin görselleri. Joker resimleri alt şeritle aynı simgeyi kullanır.

const JokerBar := preload("res://src/joker_bar.gd")
const ICONS := {
	"strawberry": preload("res://art/luck/strawberry.svg"),
	"cookie": preload("res://art/luck/cookie.svg"),
	"coin": preload("res://art/luck/coin.svg"),
	"flower": preload("res://art/luck/flower.svg"),
	"mushroom": preload("res://art/luck/mushroom.svg"),
	"seed": preload("res://art/luck/seed.svg"),
	"rainbow": preload("res://art/luck/rainbow.svg"),
	"honeycomb": preload("res://art/luck/honeycomb.svg"),
	"windmill": preload("res://art/luck/windmill.svg"),
	"star": preload("res://art/luck/star.svg"),
	"crank": preload("res://art/luck/crank.svg"),
	"ring": preload("res://art/luck/ring.svg"),
	"gear": preload("res://art/luck/gear.svg"),
	"funnel": preload("res://art/luck/funnel.svg"),
	"strainer": preload("res://art/luck/strainer.svg"),
	"magnet": preload("res://art/luck/magnet.svg"),
	"polish": preload("res://art/luck/polish.svg"),
	"twin": preload("res://art/luck/twin.svg"),
	"arm": preload("res://art/luck/arm.svg"),
	"shine": preload("res://art/luck/shine.svg"),
	"toolbox": preload("res://art/luck/toolbox.svg"),
	"basket": preload("res://art/luck/basket.svg"),
	"pocket": preload("res://art/luck/pocket.svg"),
	"shelf": preload("res://art/luck/shelf.svg"),
	"chest": preload("res://art/luck/chest.svg"),
	"spoon": preload("res://art/luck/spoon.svg"),
	"window": preload("res://art/luck/window.svg"),
}
const HONEY := preload("res://art/luck/honey.svg")
const COIN := preload("res://art/menu/coin.svg")
const GLOW := preload("res://art/luck/glow.svg")
const UNKNOWN := preload("res://art/luck/unknown.svg")
const INK := Color("583549")
const HONEY_COLOR := Color("ffb52e")
const GOLD_COLOR := Color("ffcf34")


static func icon(id: String) -> Texture2D:
	return JokerBar.ICONS[id] if JokerBar.ICONS.has(id) else ICONS[id]


static func picture(texture: Texture2D, side: float) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture
	rect.custom_minimum_size = Vector2(side, side)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return rect


static func label(text: String, size: int, center := false) -> Label:
	var result := Label.new()
	result.text = text
	result.add_theme_font_size_override("font_size", size)
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if center:
		result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return result
