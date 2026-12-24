extends RefCounted

## Jokerlerin oyuncuya görünen metinleri ve ekrandaki sırası. Kuralları LevelSession'da, nasıl kazanıldığı luck_state'tedir.
const KINDS := ["slot", "pick", "bomb", "color"]
const TITLES := {"slot": "Ek slot", "pick": "Kutu seçici", "bomb": "Bomba", "color": "Renk silici"}
const EFFECTS := {
	"slot": "Bu bölüme 1 slot ekler",
	"pick": "Arkadaki görünen kutulardan birini sırasını beklemeden slota alır, kilidi varsa açar",
	"bomb": "Dokunduğun yerdeki kareleri patlatır, oradaki anahtarları da alır",
	"color": "Seçtiğin rengi tahtadan ve kutulardan tamamen siler",
}
## Hedef seçerken gösterilen yönerge.
const HINTS := {
	"pick": "Almak istediğin kutuya dokun",
	"bomb": "Parmağını gezdir, bırakınca patlar",
	"color": "Silinecek renge dokun",
}
const MAX_STOCK := 1000000


static func gift(count: int) -> Dictionary:
	var stock := {}
	for kind in KINDS:
		stock[kind] = count
	return stock
