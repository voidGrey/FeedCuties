extends Resource

@export_range(1, 60000, 1, "or_greater", "suffix:ms") var spawn_ms: int = 180:
	set(value):
		spawn_ms = maxi(1, value)

@export_group("Joker")
@export_range(1, 1000000, 1, "suffix:gold") var slot_price: int = 60
@export_range(1, 1000000, 1, "suffix:gold") var pick_price: int = 30
@export_range(1, 1000000, 1, "suffix:gold") var bomb_price: int = 50
@export_range(1, 1000000, 1, "suffix:gold") var color_price: int = 90
## Yeni oyuncuya her jokerden verilen hediye.
@export_range(0, 100) var start_jokers: int = 1
@export_group("")
## Sunucudaki pakete ek hız paketleri. x saniye, y gold.
@export var extra_speed_packs: Array[Vector2i] = [Vector2i(300, 30), Vector2i(1800, 120)]
## Yeni oyuncunun ilk bakiyesi.
@export_range(0, 1000000, 1, "suffix:gold") var start_gold: int = 100
## En küçük ekrana sığan toplam slot. Bölümün slotları ve jokerler dahildir.
@export_range(1, 20) var max_slots: int = 7


func joker_price(kind: String) -> int:
	return get(kind + "_price")
