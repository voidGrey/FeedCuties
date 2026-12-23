extends Resource

@export_range(1, 60000, 1, "or_greater", "suffix:ms") var spawn_ms: int = 180:
	set(value):
		spawn_ms = maxi(1, value)

@export_range(1, 1000000, 1, "suffix:gold") var slot_price: int = 100
## Yeni oyuncunun ilk bakiyesi.
@export_range(0, 1000000, 1, "suffix:gold") var start_gold: int = 100
## En küçük ekrana sığan toplam slot. Bölümün slotları ve jokerler dahildir.
@export_range(1, 20) var max_slots: int = 7
