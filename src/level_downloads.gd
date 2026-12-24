extends Node

signal changed

const Codec := preload("res://src/core/level_json.gd")
const MosaicImage := preload("res://src/core/mosaic_image.gd")
const Server := preload("res://src/supabase.gd")
const GAME_SETTINGS := preload("res://config/game_settings.tres")
const Jokers := preload("res://src/core/jokers.gd")
const Looks := preload("res://src/looks.gd")
const Luck := preload("res://src/core/luck/luck_state.gd")
const PACK := 100
const LEAD := 10
const LIMIT := 5242880

var directory := "user://published"
var current := 1
var gold: int = GAME_SETTINGS.start_gold
var seconds := 0.0
## Joker adına göre eldeki adet.
var jokers := Jokers.gift(GAME_SETTINGS.start_jokers)
## Süsleme odasındaki eşyalar ve kullanılanlar. Biçimi looks.gd belirler.
var looks := Looks.start()
## Oyuncu seviyesi ve şans makinesi. Biçimini luck_state.gd belirler.
var luck := Luck.start()
var _rng := RandomNumberGenerator.new()
var settings := {"price": 50, "seconds": 600, "easy": 20, "normal": 40, "hard": 70, "extreme": 100}
const REWARDS := ["easy", "normal", "hard", "extreme"]
var _dirty := false
var busy := false
var failed := false
var started := false
var _checked := {}
var _http := HTTPRequest.new()


func _ready() -> void:
	_http.timeout = 15
	_http.body_size_limit = LIMIT
	_http.max_redirects = 0
	_http.use_threads = true
	add_child(_http)


func start() -> void:
	if not started:
		started = true
		var path := directory + "/progress"
		if FileAccess.file_exists(path):
			var saved := FileAccess.get_file_as_string(path).strip_edges()
			if saved.is_valid_int():
				current = maxi(1, saved.to_int())
				luck = Luck.parse(null, current - 1)
			else:
				_load_state(JSON.parse_string(saved))
	sync_levels()


## Geçerli bir kayıt değilse hiçbir şeyi değiştirmez.
func _load_state(state: Variant) -> bool:
	if not (state is Dictionary and Codec._integer(state.get("level"), 1, 2147483647) \
			and Codec._integer(state.get("gold"), 0, 1000000000000) \
			and (state.get("seconds") is float or state.get("seconds") is int) and state.seconds >= 0):
		return false
	current = int(state.level)
	gold = int(state.gold)
	seconds = state.seconds
	# Jokerlerden önceki kayıtlarda alan yoktur, oyuncu hediyesini alır.
	jokers = Jokers.gift(GAME_SETTINGS.start_jokers)
	var stock: Variant = state.get("jokers")
	if stock is Dictionary:
		for kind in Jokers.KINDS:
			if Codec._integer(stock.get(kind), 0, Jokers.MAX_STOCK):
				jokers[kind] = int(stock[kind])
	looks = Looks.parse(state.get("looks"))
	luck = Luck.parse(state.get("luck"), current - 1)
	return true


## Oyuncunun dosyaya alacağı yedek. Cihazdaki kayıtla aynı biçimdedir.
func export_save() -> String:
	return JSON.stringify(_state(current, gold, seconds, jokers, looks, luck))


## Yedeği mevcut ilerlemenin üzerine yazar. Bozuk dosyada veya yazılamazsa eski kayıt kalır.
func import_save(text: String) -> bool:
	var parser := JSON.new()
	if parser.parse(text) != OK:
		return false
	var previous := [current, gold, seconds, jokers, looks, luck]
	if not _load_state(parser.data):
		return false
	if not _save(current, gold, seconds):
		current = previous[0]
		gold = previous[1]
		seconds = previous[2]
		jokers = previous[3]
		looks = previous[4]
		luck = previous[5]
		return false
	# Geri dönülen aralıktaki bölümler yeniden kontrol edilsin.
	_checked.clear()
	changed.emit()
	sync_levels()
	return true


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and started and failed:
		sync_levels()


func _store(path: String, text: String) -> bool:
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		return false
	var temp := path + ".part"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null or not file.store_string(text):
		return false
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	return ok and DirAccess.rename_absolute(temp, path) == OK


func _save(level: int, balance: int, time: float, stock := jokers, style := looks, fortune := luck) -> bool:
	var state := _state(level, balance, time, stock, style, fortune)
	if not _store(directory + "/progress", JSON.stringify(state)):
		return false
	current = level
	gold = balance
	seconds = time
	jokers = stock
	looks = style
	luck = fortune
	_dirty = false
	return true


static func _state(level: int, balance: int, time: float, stock: Dictionary, style: Dictionary, fortune: Dictionary) -> Dictionary:
	return {"level": level, "gold": balance, "seconds": time, "jokers": stock, "looks": style, "luck": fortune}


## Satıştaki hız paketleri, kısadan uzuna. Orta paketin fiyatı ve süresi sunucudan gelir.
func speed_packs() -> Array[Dictionary]:
	var packs: Array[Dictionary] = [{"seconds": settings.seconds, "price": settings.price}]
	for extra: Vector2i in GAME_SETTINGS.extra_speed_packs:
		packs.append({"seconds": extra.x, "price": extra.y})
	packs.sort_custom(func(a, b): return a.seconds < b.seconds)
	return packs


## Teklif satıştaki paketlerden biriyle aynı değilse alınmaz. Fiyat ekrandayken değişmiş olabilir.
func buy(offer: Dictionary) -> bool:
	var pack := {"seconds": offer.get("seconds"), "price": offer.get("price")}
	if not pack in speed_packs() or gold < pack.price or not _save(current, gold - pack.price, seconds + pack.seconds):
		return false
	changed.emit()
	return true


## Satın alınan eşya hemen kullanılır.
func buy_look(kind: String, id: String) -> bool:
	if Looks.owns(looks, kind, id) or Looks.is_prize(kind, id) or gold < Looks.ITEMS[kind][id].price:
		return false
	var price: int = Looks.ITEMS[kind][id].price
	var style := looks.duplicate(true)
	style.owned.append(id)
	style.worn[kind] = id
	if not _save(current, gold - price, seconds, jokers, style):
		return false
	changed.emit()
	return true


func wear(kind: String, id: String) -> bool:
	if not Looks.owns(looks, kind, id):
		return false
	var style := looks.duplicate(true)
	style.worn[kind] = id
	if not _save(current, gold, seconds, jokers, style):
		return false
	changed.emit()
	return true


func use_joker(kind: String) -> bool:
	var stock := jokers.duplicate()
	stock[kind] = stock.get(kind, 0) - 1
	if stock[kind] < 0 or not _save(current, gold, seconds, stock):
		return false
	changed.emit()
	return true


## Makineyi çevirir ve kazancı aynı anda kaydeder. Sonuç ekranda canlanırken oyun kapansa da ödül durur.
## Hak yoksa veya kayıt yazılamazsa boş sözlük döner ve hiçbir şey değişmez.
func spin_luck() -> Dictionary:
	var fortune := luck.duplicate(true)
	var result := Luck.spin(fortune, jokers, Looks.missing_prizes(looks), _rng)
	if result.is_empty():
		return {}
	var stock := jokers.duplicate()
	for kind in result.won:
		stock[kind] = stock.get(kind, 0) + 1
	var style := looks
	if result.has("chest") and not result.chest.look.is_empty():
		style = looks.duplicate(true)
		style.owned.append(result.chest.look)
	if not _save(current, gold + result.gold, seconds, stock, style, fortune):
		return {}
	changed.emit()
	return result


## Sıradaki seçimi yapar. Seçenekler kayıtlıdır, oyunu kapatıp açmak onları değiştirmez.
func choose_luck(index: int) -> bool:
	var fortune := luck.duplicate(true)
	if not Luck.choose(fortune, index, _rng) or not _save(current, gold, seconds, jokers, looks, fortune):
		return false
	changed.emit()
	return true


## Makine anlatımının görüldüğünü kaydeder.
func see_guide() -> bool:
	var fortune := luck.duplicate(true)
	fortune.guide = 1
	return _save(current, gold, seconds, jokers, looks, fortune)


func can_rescue(n: int) -> bool:
	return n == current and Luck.can_rescue(luck, n)


## Son şans çevirmesi. Çıkan joker cepteki sınıra bakılmadan eklenir, çünkü hemen kullanılır.
func rescue(n: int, kinds: Array) -> Dictionary:
	if not can_rescue(n):
		return {}
	var fortune := luck.duplicate(true)
	var result := Luck.rescue(fortune, n, kinds, _rng)
	if result.is_empty():
		return {}
	var stock := jokers.duplicate()
	if not result.kind.is_empty():
		stock[result.kind] = stock.get(result.kind, 0) + 1
	if not _save(current, gold, seconds, stock, looks, fortune):
		return {}
	changed.emit()
	return result


func consume(delta: float) -> void:
	var previous := seconds
	seconds = maxf(0.0, seconds - delta)
	_dirty = true
	if ceili(previous) != ceili(seconds):
		flush_time()


func flush_time() -> void:
	if _dirty:
		_save(current, gold, seconds)


func complete(n: int, difficulty := 0, xp := 0) -> bool:
	if n != current or difficulty < 0 or difficulty >= REWARDS.size():
		return false
	var fortune := luck.duplicate(true)
	var gift: int = Luck.win(fortune, difficulty, xp, _rng).gold
	if not _save(n + 1, gold + settings[REWARDS[difficulty]] + gift, seconds, jokers, looks, fortune):
		return false
	changed.emit()
	sync_levels()
	return true


func _path(n: int) -> String:
	return directory + "/%d.json" % n


func _read(n: int) -> Dictionary:
	if not FileAccess.file_exists(_path(n)):
		return {}
	return Codec.decode(JSON.parse_string(FileAccess.get_file_as_string(_path(n))))


func playable() -> Dictionary:
	var doc := _read(current)
	return {} if doc.is_empty() else Codec.to_level(doc)


func has_current() -> bool:
	return FileAccess.file_exists(_path(current))


## Resmi cihazda duran tamamlanmış bölümler, en yenisi önce.
func completed() -> Array[int]:
	var result: Array[int] = []
	for n in range(current - 1, 0, -1):
		if FileAccess.file_exists(_path(n)):
			result.append(n)
	return result


func picture(n: int) -> Image:
	var doc := _read(n)
	return null if doc.is_empty() else MosaicImage.build(doc.cells, doc.palette)


## Bölüm dosyası değişince değişir. Dosya yoksa boştur.
func picture_key(n: int) -> String:
	return "%d-%s" % [n, FileAccess.get_md5(_path(n))] if FileAccess.file_exists(_path(n)) else ""


func _fetch(path: String) -> Variant:
	return await _request(_http, path)


func _request(http: HTTPRequest, path: String) -> Variant:
	if http.request(Server.HOST + path, ["apikey: " + Server.KEY]) != OK:
		return null
	var reply: Array = await http.request_completed
	if reply[0] != HTTPRequest.RESULT_SUCCESS or reply[1] != 200:
		return null
	var parser := JSON.new()
	if parser.parse(reply[3].get_string_from_utf8()) != OK:
		return null
	return parser.data


static func packs(n: int) -> Array:
	var first := n - (n - 1) % PACK
	var result := [first]
	if n >= first + PACK - LEAD - 1:
		result.append(first + PACK)
	return result


func sync_levels(force := false) -> void:
	if busy:
		return
	busy = true
	failed = false
	changed.emit()
	var attempted := {}
	while true:
		var first := 0
		for candidate in packs(current):
			if not attempted.has(candidate) and (force or not _checked.has(candidate)):
				first = candidate
				break
		if first == 0:
			break
		attempted[first] = true
		if await _download_pack(first):
			_checked[first] = true
		else:
			_checked.erase(first)
			failed = true
	busy = false
	changed.emit()


func _download_pack(first: int) -> bool:
	var low := maxi(current, first)
	var high := first + PACK - 1
	var page: Variant = await _fetch("/rest/v1/fc_levels?select=n,revision,path&published=eq.true&n=gte.%d&n=lte.%d&order=n&limit=100" % [low, high])
	if not page is Array or page.size() > PACK:
		return false
	var available := {}
	for row in page:
		if not row is Dictionary or not Codec._integer(row.get("n"), low, high) or not Codec._integer(row.get("revision"), 1, 2147483647):
			return false
		var path: Variant = row.get("path")
		if not Server.valid_level_path(path):
			return false
		available[int(row.n)] = row
	# Yalnızca geçerli katalog yanıtı yayından kaldırılan bölümleri geçersiz kılar.
	for n in range(low, high + 1):
		if not available.has(n) and FileAccess.file_exists(_path(n)):
			if DirAccess.remove_absolute(_path(n)) != OK:
				return false
	var ok := true
	for n in available:
		var row: Dictionary = available[n]
		if FileAccess.file_exists(_path(n)):
			await get_tree().process_frame
		var old := _read(n)
		if old.get("_revision", 0) >= row.revision:
			continue
		var raw: Variant = await _fetch("/storage/v1/object/authenticated/fc-levels/" + row.path)
		if raw == null:
			return false
		var doc := Codec.decode(raw)
		if doc.is_empty():
			ok = false
			continue
		doc._revision = int(row.revision)
		if not _store(_path(n), JSON.stringify(doc)):
			return false
		if n == current:
			changed.emit()
	return ok


func _apply_settings(data: Variant) -> bool:
	if not data is Dictionary or not Codec._integer(data.get("price"), 1, 1000000) or not Codec._integer(data.get("seconds"), 1, 86400):
		return false
	for key in REWARDS:
		if not Codec._integer(data.get(key), 20, 100):
			return false
	var validated := {}
	for key in settings:
		validated[key] = int(data[key])
	settings = validated
	return true


func refresh_settings(now := int(Time.get_unix_time_from_system())) -> void:
	var path := directory + "/economy"
	if FileAccess.file_exists(path):
		var cache = JSON.parse_string(FileAccess.get_file_as_string(path))
		if cache is Dictionary:
			_apply_settings(cache.get("settings"))
			if Codec._integer(cache.get("attempt"), 0, 1000000000000) and now - cache.attempt < 86400:
				return
	# Başarısız istekler de günlük sınıra dahil.
	if not _store(path, JSON.stringify({"attempt": now, "settings": settings})):
		return
	var rows = await _fetch_settings()
	if rows is Array and rows.size() == 1 and _apply_settings(rows[0]):
		_store(path, JSON.stringify({"attempt": now, "settings": settings}))
		changed.emit()


func _fetch_settings() -> Variant:
	var request := HTTPRequest.new()
	request.timeout = 10
	request.body_size_limit = 4096
	request.max_redirects = 0
	add_child(request)
	var data = await _request(request, "/rest/v1/fc_economy?select=price,seconds,easy,normal,hard,extreme")
	request.queue_free()
	return data
