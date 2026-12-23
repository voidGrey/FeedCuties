extends RefCounted

## Jokerlerin oyuncuya görünen metinleri ve ekrandaki sırası. Kuralları LevelSession'da, fiyatları game_settings'tedir.
const KINDS := ["slot", "pick", "bomb", "color"]
const TITLES := {"slot": "Ek slot", "pick": "Kutu seç", "bomb": "Bomba", "color": "Renk silici"}
const EFFECTS := {
	"slot": "Bu bölüme 1 slot ekler",
	"pick": "Arkadaki görünen kutulardan birini sırasını beklemeden slota alır",
	"bomb": "Dokunduğun yerdeki kareleri her renkten patlatır",
	"color": "Seçtiğin rengi tahtadan ve kutulardan tamamen siler",
}
## Mağaza satırına sığan kısa anlatım.
const SHORT_EFFECTS := {
	"slot": "Bölüme 1 slot ekler",
	"pick": "Arkadaki kutuyu öne alır",
	"bomb": "Dokunduğun yeri patlatır",
	"color": "Bir rengi tamamen siler",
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
