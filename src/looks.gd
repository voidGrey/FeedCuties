extends RefCounted

## Süsleme odasında satılan eşyalar. Yeni eşya eklemek için bu listeye bir satır ve bir görsel yeter.
## Her türün ilk eşyası bedavadır ve herkeste vardır. Kimlikler kayda yazılır, değiştirilmez.
const KINDS := ["unit", "hat", "floor", "box", "party"]
## Bütün görseller `art` içindedir. Birimlerin kanadı `wing`, kutuların rengi değişmeyen süsü `top` ile ayrılır.
## Satılmayan, yalnızca şans makinesinden çıkan eşyada fiyat yerine `prize` yazar.
## Koyu zeminde (`dark`) doğrudan zemine yazılan metinler açık renge döner.
const ITEMS := {
	"unit": {
		"bee": {"title": "Arı", "price": 0, "art": preload("res://art/bee.svg"), "wing": preload("res://art/bee_wing.svg")},
		"chick": {"title": "Civciv", "price": 200, "art": preload("res://art/looks/units/chick.svg"), "wing": preload("res://art/looks/units/chick_wing.svg")},
		"ladybug": {"title": "Uğur böceği", "price": 200, "art": preload("res://art/looks/units/ladybug.svg"), "wing": preload("res://art/looks/units/ladybug_wing.svg")},
		"bat": {"title": "Yarasa", "price": 250, "art": preload("res://art/looks/units/bat.svg"), "wing": preload("res://art/looks/units/bat_wing.svg")},
		"butterfly": {"title": "Kelebek", "price": 300, "art": preload("res://art/looks/units/butterfly.svg"), "wing": preload("res://art/looks/units/butterfly_wing.svg")},
		"dragon": {"title": "Ejderha", "price": 400, "art": preload("res://art/looks/units/dragon.svg"), "wing": preload("res://art/looks/units/dragon_wing.svg")},
		"queen": {"title": "Kraliçe arı", "prize": true, "art": preload("res://art/looks/units/queen.svg"), "wing": preload("res://art/looks/units/queen_wing.svg")},
	},
	"hat": {
		"no_hat": {"title": "Sade", "price": 0, "art": null},
		"bow": {"title": "Fiyonk", "price": 100, "art": preload("res://art/looks/hats/bow.svg")},
		"cone": {"title": "Külah", "price": 150, "art": preload("res://art/looks/hats/cone.svg")},
		"top_hat": {"title": "Silindir", "price": 200, "art": preload("res://art/looks/hats/tophat.svg")},
		"crown": {"title": "Taç", "price": 250, "art": preload("res://art/looks/hats/crown.svg")},
		"honeypot": {"title": "Bal küpü", "prize": true, "art": preload("res://art/looks/hats/honeypot.svg")},
	},
	"floor": {
		"wood": {"title": "Tahta", "price": 0, "art": preload("res://art/wood.svg")},
		"garden": {"title": "Bahçe", "price": 200, "art": preload("res://art/looks/floors/garden.svg")},
		"beach": {"title": "Sahil", "price": 200, "art": preload("res://art/looks/floors/beach.svg")},
		"snow": {"title": "Kış", "price": 200, "art": preload("res://art/looks/floors/snow.svg")},
		"candy": {"title": "Şeker", "price": 250, "art": preload("res://art/looks/floors/candy.svg")},
		"forest": {"title": "Gece ormanı", "price": 300, "art": preload("res://art/looks/floors/forest.svg"), "dark": true},
		"ocean": {"title": "Deniz altı", "price": 300, "art": preload("res://art/looks/floors/ocean.svg"), "dark": true},
		"space": {"title": "Uzay", "price": 350, "art": preload("res://art/looks/floors/space.svg"), "dark": true},
		"hive": {"title": "Kovan", "prize": true, "art": preload("res://art/looks/floors/hive.svg")},
	},
	"box": {
		"cube": {"title": "Küp", "price": 0, "art": preload("res://art/cube.png"), "top": null},
		"jelly": {"title": "Jöle", "price": 150, "art": preload("res://art/looks/boxes/jelly.svg"), "top": preload("res://art/looks/boxes/jelly_top.svg")},
		"plush": {"title": "Peluş", "price": 150, "art": preload("res://art/looks/boxes/plush.svg"), "top": preload("res://art/looks/boxes/plush_top.svg")},
		"crate": {"title": "Sandık", "price": 200, "art": preload("res://art/looks/boxes/crate.svg"), "top": preload("res://art/looks/boxes/crate_top.svg")},
		"honey": {"title": "Petek", "price": 250, "art": preload("res://art/looks/boxes/honey.svg"), "top": preload("res://art/looks/boxes/honey_top.svg")},
		"cat": {"title": "Kedi", "price": 300, "art": preload("res://art/looks/boxes/cat.svg"), "top": preload("res://art/looks/boxes/cat_top.svg")},
		"crystal": {"title": "Kristal", "price": 300, "art": preload("res://art/looks/boxes/crystal.svg"), "top": preload("res://art/looks/boxes/crystal_top.svg")},
		"golden": {"title": "Altın", "prize": true, "art": preload("res://art/looks/boxes/golden.svg"), "top": preload("res://art/looks/boxes/golden_top.svg")},
	},
	"party": {
		"confetti": {"title": "Konfeti", "price": 0, "art": preload("res://art/looks/party/confetti.svg")},
		"hearts": {"title": "Kalpler", "price": 150, "art": preload("res://art/looks/party/heart.svg")},
		"stars": {"title": "Yıldızlar", "price": 150, "art": preload("res://art/looks/party/star.svg")},
		"drops": {"title": "Bal damlası", "prize": true, "art": preload("res://art/looks/party/drop.svg")},
	},
}
const DARK_FLOOR_TEXT := Color("fff9ee")


static func default_id(kind: String) -> String:
	return ITEMS[kind].keys()[0]


## Yeni oyuncunun eşyaları. `owned` yalnızca satın alınanları, `worn` her türde kullanılanı tutar.
static func start() -> Dictionary:
	var defaults := {}
	for kind in KINDS:
		defaults[kind] = default_id(kind)
	return {"owned": [], "worn": defaults}


static func owns(state: Dictionary, kind: String, id: String) -> bool:
	return id == default_id(kind) or id in state.owned


static func is_prize(kind: String, id: String) -> bool:
	return ITEMS[kind][id].get("prize", false)


## Makineden henüz çıkmamış eşyalar.
static func missing_prizes(state: Dictionary) -> Array:
	var missing := []
	for kind in KINDS:
		missing.append_array(ITEMS[kind].keys().filter(func(id): return is_prize(kind, id) and not owns(state, kind, id)))
	return missing


## Kimliği bilinen eşyanın türü. Kimlikler bütün türlerde tektir.
static func kind_of(id: String) -> String:
	for kind in KINDS:
		if ITEMS[kind].has(id):
			return kind
	return ""


static func worn(state: Dictionary, kind: String) -> Dictionary:
	return ITEMS[kind][state.worn[kind]]


## Zemine doğrudan yazılan metni zemine göre okunur tutar.
static func tint_text(label: Label, floor_item: Dictionary) -> void:
	if floor_item.get("dark", false):
		label.add_theme_color_override("font_color", DARK_FLOOR_TEXT)
	else:
		label.remove_theme_color_override("font_color")


## Kayıttan okur. Tanınmayan veya sahip olunmayan eşyalar başlangıç hâline döner.
static func parse(data: Variant) -> Dictionary:
	var state := start()
	if not data is Dictionary:
		return state
	var owned: Variant = data.get("owned")
	var chosen: Variant = data.get("worn")
	for kind in KINDS:
		for id in ITEMS[kind]:
			if owned is Array and id != default_id(kind) and id in owned:
				state.owned.append(id)
		var id: Variant = chosen.get(kind) if chosen is Dictionary else null
		if id is String and ITEMS[kind].has(id) and owns(state, kind, id):
			state.worn[kind] = id
	return state
