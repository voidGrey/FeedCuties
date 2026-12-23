extends RefCounted

## Şans makinesinin resimleri, parçaları, geliştirmeleri ve gizli birleşimleri.
## Kimlikler kayda yazılır, değiştirilmez. Etkileri luck_spin.gd ve luck_state.gd işler.
const Jokers := preload("res://src/core/jokers.gd")

## `weight` seçeneklerde çıkma payıdır.
const PICTURES := {
	"strawberry": {"title": "Çilek", "effect": "2 bal verir", "weight": 0},
	"cookie": {"title": "Kurabiye", "effect": "4 bal verir", "weight": 6},
	"coin": {"title": "Para", "effect": "5 gold verir", "weight": 5},
	"flower": {"title": "Çiçek", "effect": "Yanındaki resimlerin balını ikiye katlar", "weight": 5},
	"mushroom": {"title": "Mantar", "effect": "2 bal verir. İki mantar birlikte çıkarsa her biri 7 bal verir", "weight": 5},
	"seed": {"title": "Filiz", "effect": "1 bal verir. Her çıkışında 2 bal büyür", "weight": 5},
	"slot": {"title": "Ek slot", "effect": "İki tanesi birlikte çıkarsa Ek slot jokeri verir", "weight": 3},
	"pick": {"title": "Kutu seç", "effect": "İki tanesi birlikte çıkarsa Kutu seç jokeri verir", "weight": 3},
	"bomb": {"title": "Bomba", "effect": "İki tanesi birlikte çıkarsa Bomba jokeri verir", "weight": 3},
	"color": {"title": "Renk silici", "effect": "İki tanesi birlikte çıkarsa Renk silici jokeri verir", "weight": 2},
	"rainbow": {"title": "Gökkuşağı", "effect": "Yanındaki resmin aynısı olur", "weight": 3},
	"honeycomb": {"title": "Petek", "effect": "Çıkan her farklı resim için 2 bal verir", "weight": 4},
	"windmill": {"title": "Fırıldak", "effect": "1 bal ve bedava bir çevirme verir", "weight": 3},
	"star": {"title": "Yıldız", "effect": "Yanındaki resimleri altına çevirir", "weight": 2},
}
const PARTS := {
	"crank": {"title": "Yedek kol", "effect": "Her bölümden sonra 1 fazla çevirme"},
	"ring": {"title": "Halka", "effect": "İlk ve son pencere de yan yana sayılır"},
	"gear": {"title": "Dişli", "effect": "Yan yana gelen aynı resimler 6 bal ekler"},
	"funnel": {"title": "Huni", "effect": "Az bal gelen çevirmeye 4 bal ekler"},
	"strainer": {"title": "Süzgeç", "effect": "Makinedeki bütün Çilekleri çıkarır"},
	"magnet": {"title": "Mıknatıs", "effect": "Tek çıkan joker resmi de bazen joker verir"},
	"polish": {"title": "Cila bezi", "effect": "Altın resimler 3 kat sık çıkar"},
	"twin": {"title": "Çift yay", "effect": "İkinci pencerenin balı ve goldu iki kez sayılır"},
}
## Seviye atlayınca seçilen kalıcı geliştirmeler. `most` kaç kez alınabileceğidir.
const UPGRADES := {
	"arm": {"title": "Güçlü kol", "effect": "Her bölümden sonra 1 fazla çevirme", "most": 2, "level": 3},
	"shine": {"title": "Parlatıcı", "effect": "Altın resimler daha sık çıkar", "most": 4, "level": 2},
	"toolbox": {"title": "Takım çantası", "effect": "Her tura takılı bir parçayla başla", "most": 1, "level": 4},
	"basket": {"title": "Dolu sepet", "effect": "Her tura fazladan 2 resimle başla", "most": 2, "level": 2},
	"pocket": {"title": "Joker cebi", "effect": "Her jokerden 1 tane daha taşı", "most": 2, "level": 2},
	"shelf": {"title": "Geniş raf", "effect": "Seçimlerde 4 seçenek gelir", "most": 1, "level": 3},
	"chest": {"title": "Büyük sandık", "effect": "Tur sonu goldu 20 artar", "most": 3, "level": 2},
	"spoon": {"title": "Bal kaşığı", "effect": "Her tura 6 bal ile başla", "most": 3, "level": 2},
	"window": {"title": "Dördüncü pencere", "effect": "Makine her çevirmede 4 resim gösterir", "most": 1, "level": 6},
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
