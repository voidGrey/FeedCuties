extends RefCounted

## Şans makinesinin resimleri, parçaları, geliştirmeleri ve gizli birleşimleri.
## Kimlikler kayda yazılır, değiştirilmez. Etkileri luck_spin.gd ve luck_state.gd işler.
const Jokers := preload("res://src/core/jokers.gd")

## `weight` seçeneklerde çıkma payıdır.
const PICTURES := {
	"strawberry": {"title": "Çilek", "effect": "2 bal verir", "weight": 0},
	"cookie": {"title": "Kurabiye", "effect": "4 bal verir", "weight": 6},
	"coin": {"title": "Para", "effect": "5 gold verir", "weight": 5},
	"flower": {"title": "Çiçek", "effect": "1 bal verir, yanındakilerin balını ikiye katlar", "weight": 5},
	"mushroom": {"title": "Mantar", "effect": "Tek gelirse 2 bal verir. İki mantar gelirse her biri 7 bal verir", "weight": 5},
	"seed": {"title": "Filiz", "effect": "1 bal verir. Her gelişinde büyür, sonraki sefer 2 bal fazla verir", "weight": 5},
	"slot": {"title": "Ek slot", "effect": "2 tane gelirse Ek slot jokeri kazanırsın", "weight": 3},
	"pick": {"title": "Kutu seçici", "effect": "2 tane gelirse Kutu seçici jokeri kazanırsın", "weight": 3},
	"bomb": {"title": "Bomba", "effect": "2 tane gelirse Bomba jokeri kazanırsın", "weight": 3},
	"color": {"title": "Renk silici", "effect": "2 tane gelirse Renk silici jokeri kazanırsın", "weight": 2},
	"rainbow": {"title": "Gökkuşağı", "effect": "Yanındaki resmin aynısına dönüşür", "weight": 3},
	"honeycomb": {"title": "Petek", "effect": "Gelen her farklı resim için 2 bal verir", "weight": 4},
	"windmill": {"title": "Fırıldak", "effect": "1 bal verir ve bir kez daha çevirtir", "weight": 3},
	"star": {"title": "Yıldız", "effect": "1 bal verir, yanındaki resimleri altına dönüştürür", "weight": 2},
}
const PARTS := {
	"crank": {"title": "Yedek kol", "effect": "Her bölümden sonra bir kez daha çevirirsin"},
	"ring": {"title": "Halka", "effect": "İlk ve son resim de yan yana sayılır"},
	"gear": {"title": "Dişli", "effect": "Yan yana iki aynı resim gelince 6 bal daha kazanırsın"},
	"funnel": {"title": "Huni", "effect": "5 baldan az kazandığında 4 bal ekler"},
	"strainer": {"title": "Süzgeç", "effect": "Çilekleri makineden çıkarır, diğer resimler daha sık gelir"},
	"magnet": {"title": "Mıknatıs", "effect": "Tek bir joker resmiyle de bazen joker kazanırsın"},
	"polish": {"title": "Parlatma bezi", "effect": "Altın resimler 3 kat daha sık gelir"},
	"twin": {"title": "Çift yay", "effect": "Soldan ikinci resim 2 kat bal ve gold verir"},
}
## Seviye atlayınca seçilen kalıcı geliştirmeler. `most` kaç kez alınabileceğidir.
const UPGRADES := {
	"arm": {"title": "Güçlü kol", "effect": "Her bölümden sonra bir kez daha çevirirsin", "most": 2, "level": 3},
	"shine": {"title": "Parlatıcı", "effect": "Altın resimler daha sık gelir", "most": 4, "level": 2},
	"toolbox": {"title": "Takım çantası", "effect": "Makine sıfırlanınca bir parça hazır gelir", "most": 1, "level": 4},
	"basket": {"title": "Dolu sepet", "effect": "Makine sıfırlanınca 2 resim fazladan gelir", "most": 2, "level": 2},
	"pocket": {"title": "Joker cebi", "effect": "Her jokerden 1 tane fazla taşıyabilirsin", "most": 2, "level": 2},
	"shelf": {"title": "Geniş raf", "effect": "Resim, parça ve geliştirme seçerken 4 seçeneğin olur", "most": 1, "level": 3},
	"chest": {"title": "Büyük sandık", "effect": "Dolu kavanozun sandığından 20 gold fazla çıkar", "most": 3, "level": 2},
	"spoon": {"title": "Bal kaşığı", "effect": "Yeni kavanoz 6 balla başlar", "most": 3, "level": 2},
	"window": {"title": "Dördüncü pencere", "effect": "Her çevirişte 3 yerine 4 resim gelir", "most": 1, "level": 6},
}
const START_BAG := ["strawberry", "strawberry", "strawberry", "coin", "pick", "pick", "bomb", "bomb"]
## Tamamlanan her tur sıradakini açar.
const UNLOCKS := ["rainbow", "magnet", "honeycomb", "polish", "windmill", "twin", "star"]
## Gizli birleşimler. Resimlerin sırası önemsizdir. Ödül `honey`, `gold` veya `joker` olur.
const COMBOS := {
	"field": {"title": "Çilek tarlası", "of": ["strawberry", "strawberry", "strawberry"], "honey": 12},
	"cake": {"title": "Çilekli pasta", "of": ["strawberry", "strawberry", "cookie"], "honey": 8},
	"picnic": {"title": "Piknik", "of": ["strawberry", "cookie", "flower"], "honey": 12},
	"garden": {"title": "Küçük bahçe", "of": ["flower", "mushroom", "seed"], "honey": 18},
	"treasure": {"title": "Hazine avı", "of": ["coin", "bomb", "pick"], "gold": 25},
	"rain": {"title": "Para yağmuru", "of": ["coin", "coin", "coin"], "gold": 40},
	"forest": {"title": "Orman masalı", "of": ["mushroom", "mushroom", "honeycomb"], "honey": 20},
	"mill": {"title": "Değirmen kurabiyesi", "of": ["windmill", "cookie", "seed"], "honey": 18},
	"painter": {"title": "Ressam", "of": ["rainbow", "flower", "color"], "joker": "color"},
	"fireworks": {"title": "Havai fişek", "of": ["star", "bomb", "coin"], "joker": "bomb"},
}


static func is_joker(picture: String) -> bool:
	return picture in Jokers.KINDS


## Resimlerin sırasından bağımsız olarak uyan ilk birleşim. Uyan yoksa boş metin.
static func combo_of(shown: Array) -> String:
	for id in COMBOS:
		var left := shown.duplicate()
		var fits := true
		for picture in COMBOS[id].of:
			var at := left.find(picture)
			fits = fits and at >= 0
			if at >= 0:
				left.remove_at(at)
		if fits:
			return id
	return ""


## Biten tur sayısına göre seçeneklere girebilen kimlikler.
static func unlocked(ids: Array, tours: int) -> Array:
	return ids.filter(func(id): return UNLOCKS.find(id) < tours)
