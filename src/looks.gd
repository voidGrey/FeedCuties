extends RefCounted

## Süsleme odasında satılan eşyalar. Yeni eşya eklemek için bu listeye bir satır ve bir görsel yeter.
## Her türün ilk eşyası bedavadır ve herkeste vardır. Kimlikler kayda yazılır, değiştirilmez.
const KINDS := ["bee", "floor", "party"]
const TITLES := {"bee": "Arı", "floor": "Zemin", "party": "Kutlama"}
const COUNTED := {"bee": "kostüm", "floor": "zemin", "party": "kutlama"}
const ITEMS := {
	"bee": {
		"plain": {"title": "Sade", "price": 0, "art": null},
		"bow": {"title": "Fiyonk", "price": 100, "art": preload("res://art/looks/bow.svg")},
		"party_hat": {"title": "Külah", "price": 150, "art": preload("res://art/looks/party.svg")},
		"top_hat": {"title": "Silindir", "price": 200, "art": preload("res://art/looks/tophat.svg")},
		"crown": {"title": "Taç", "price": 250, "art": preload("res://art/looks/crown.svg")},
	},
	"floor": {
		"wood": {"title": "Tahta", "price": 0, "art": preload("res://art/wood.svg")},
		"picnic": {"title": "Piknik", "price": 150, "art": preload("res://art/looks/picnic.svg")},
		"meadow": {"title": "Çimen", "price": 200, "art": preload("res://art/looks/meadow.svg")},
		"night": {"title": "Gece", "price": 200, "art": preload("res://art/looks/night.svg")},
	},
	"party": {
		"confetti": {"title": "Konfeti", "price": 0, "art": preload("res://art/looks/confetti.svg")},
		"hearts": {"title": "Kalpler", "price": 150, "art": preload("res://art/looks/heart.svg")},
		"stars": {"title": "Yıldızlar", "price": 150, "art": preload("res://art/looks/star.svg")},
	},
}


static func default_id(kind: String) -> String:
	return ITEMS[kind].keys()[0]


## Yeni oyuncunun eşyaları. `owned` yalnızca satın alınanları, `worn` her türde kullanılanı tutar.
static func start() -> Dictionary:
	var worn := {}
	for kind in KINDS:
		worn[kind] = default_id(kind)
	return {"owned": [], "worn": worn}


static func owns(state: Dictionary, kind: String, id: String) -> bool:
	return id == default_id(kind) or id in state.owned


static func art(state: Dictionary, kind: String) -> Texture2D:
	return ITEMS[kind][state.worn[kind]].art


## Kayıttan okur. Tanınmayan veya sahip olunmayan eşyalar başlangıç hâline döner.
static func parse(data: Variant) -> Dictionary:
	var state := start()
	if not data is Dictionary:
		return state
	var owned: Variant = data.get("owned")
	var worn: Variant = data.get("worn")
	for kind in KINDS:
		for id in ITEMS[kind]:
			if owned is Array and id != default_id(kind) and id in owned:
				state.owned.append(id)
		var id: Variant = worn.get(kind) if worn is Dictionary else null
		if id is String and ITEMS[kind].has(id) and owns(state, kind, id):
			state.worn[kind] = id
	return state
