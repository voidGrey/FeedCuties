extends RefCounted

## Oyuncunun seviyesi ve şans makinesinin kaydı. İşlevler verilen sözlüğü değiştirir,
## kaydetmek çağıranın işidir. Çevirmenin sonucu ekranda canlanmadan önce burada kesinleşir.
const Items := preload("res://src/core/luck/luck_items.gd")
const Spin := preload("res://src/core/luck/luck_spin.gd")
const Codec := preload("res://src/core/level_json.gd")

## Bir tur, kazanılan bu kadar bölümdür. Son bölümün balı iki kat sayılır.
const TOUR := 5
const PART_STEPS := [2, 4]
## Easy, Normal, Hard ve Extreme galibiyetinin çevirme sayısı.
const SPINS := [2, 2, 3, 4]
const WINDOWS := 3
const PART_SLOTS := 3
const GOAL := 80
const GOAL_STEP := 24
const MOST_TIER := 15
const GROWTH := 2
const SPOON := 6
const GOLDEN_CHANCE := 0.03
const SHINE_CHANCE := 0.015
const JACKPOT_CHANCE := 0.02
const JACKPOT := {"honey": 25, "gold": 40}
const MAGNET_CHANCE := 0.25
## Art arda bu kadar çevirmede joker çıkmazsa sıradaki kesin verir.
const DRY_SPINS := 3
const POCKET := 3
## Cebe sığmayan joker yerine verilen gold.
const SPARE_GOLD := 15
const DISCOVERY_GOLD := 30
const BIG_CHEST := 60
const BIG_CHEST_STEP := 6
const SMALL_CHEST := 20
const LOOK_CHANCE := 0.5
const RESCUE_CHANCE := 0.4
const FIRST_LEVEL_XP := 60
const LEVEL_XP_STEP := 35
const FULL_LEVEL_GOLD := 100
## Makineden önce bölüm bitirmiş oyuncunun hediye çevirmeleri.
const WELCOME_SPINS := 3
const LIMIT := 1000000


static func start() -> Dictionary:
	return {"level": 1, "xp": 0, "ups": 0, "upgrades": {}, "spins": 0, "free": 0, "step": 0, "tier": 0, "honey": 0,
		"bag": Items.START_BAG.duplicate(), "parts": [], "growth": 0, "tours": 0, "dry": 0, "picks": [], "options": [],
		"book": [], "rescued": 0, "plain_chests": 0, "guide": 0}


static func xp_needed(level: int) -> int:
	return FIRST_LEVEL_XP + LEVEL_XP_STEP * (level - 1)


static func goal(state: Dictionary) -> int:
	return GOAL + GOAL_STEP * int(state.tier)


static func owned(state: Dictionary, upgrade: String) -> int:
	return state.upgrades.get(upgrade, 0)


static func windows(state: Dictionary) -> int:
	return WINDOWS + owned(state, "window")


static func pocket(state: Dictionary) -> int:
	return POCKET + owned(state, "pocket")


static func chest_gold(state: Dictionary) -> int:
	return BIG_CHEST + BIG_CHEST_STEP * int(state.tier) + 20 * owned(state, "chest")


## Sıradaki iş: "upgrade", "spin", "picture", "part" veya iş kalmadıysa boş metin.
static func next(state: Dictionary) -> String:
	if state.ups > 0:
		return "upgrade"
	if state.spins + state.free > 0:
		return "spin"
	return "" if state.picks.is_empty() else state.picks[0]


## Kazanılan bölümü işler. Atlanan seviye sayısını ve geliştirme kalmadıysa hediye goldu döndürür.
static func win(state: Dictionary, difficulty: int, xp: int, rng: RandomNumberGenerator) -> Dictionary:
	var result := {"levels": 0, "gold": 0}
	if state.step < TOUR:
		state.step += 1
		if state.step < TOUR:
			state.picks.append("picture")
		if state.step in PART_STEPS:
			state.picks.append("part")
	state.spins += SPINS[difficulty] + owned(state, "arm") + (1 if "crank" in state.parts else 0)
	state.xp += xp
	while state.xp >= xp_needed(state.level):
		state.xp -= xp_needed(state.level)
		state.level += 1
		result.levels += 1
		if _upgrades_left(state) > state.ups:
			state.ups += 1
		else:
			result.gold += FULL_LEVEL_GOLD
	_fill_options(state, rng)
	return result


## Seçeneklerden birini uygular. Geçersiz seçimde kayıt değişmez.
static func choose(state: Dictionary, index: int, rng: RandomNumberGenerator) -> bool:
	if index < 0 or index >= state.options.size():
		return false
	var id: String = state.options[index]
	match next(state):
		"upgrade":
			state.ups -= 1
			state.upgrades[id] = owned(state, id) + 1
			_apply_now(state, id, rng)
		"picture":
			state.picks.pop_front()
			state.bag.append_array([id, id])
		"part":
			state.picks.pop_front()
			_mount(state, id)
		_:
			return false
	state.options = []
	_fill_options(state, rng)
	return true


## Makineyi bir kez çevirir. `stock` eldeki jokerler, `missing` makineden çıkabilecek süslerdir.
## Sonuçtaki `won` jokerleri cebe, `gold` bakiyeye eklenir. Çevirecek hak yoksa boş sözlük döner.
static func spin(state: Dictionary, stock: Dictionary, missing: Array, rng: RandomNumberGenerator) -> Dictionary:
	if next(state) != "spin":
		return {}
	var free: bool = state.free > 0
	state["free" if free else "spins"] -= 1
	var shown := _draw(state.bag, windows(state), rng)
	var forced: bool = state.dry >= DRY_SPINS
	if forced:
		_force_joker(shown, rng)
	var golden := []
	var chance: float = (GOLDEN_CHANCE + SHINE_CHANCE * owned(state, "shine")) * (3 if "polish" in state.parts else 1)
	for i in shown.size():
		golden.append(rng.randf() < chance)
	var result := Spin.score(shown, golden, state.parts, state.growth)
	result.merge({"shown": shown, "free": free, "lucky": forced, "jackpot": rng.randf() < JACKPOT_CHANCE, "double": state.step == TOUR})
	if "magnet" in state.parts and result.jokers.is_empty():
		var singles: Array = shown.filter(Items.is_joker)
		if not singles.is_empty() and rng.randf() < MAGNET_CHANCE:
			result.jokers.append(singles[rng.randi_range(0, singles.size() - 1)])
			result.notes.append({"title": "Mıknatıs", "honey": 0})
	if result.jackpot:
		result.honey += JACKPOT.honey
		result.gold += JACKPOT.gold
	if result.double:
		result.honey *= 2
	state.dry = 0 if result.jokers else state.dry + 1
	state.growth = mini(state.growth + GROWTH * result.seeds, LIMIT)
	if result.windmill and not free:
		state.free += 1
	result.discovered = not result.combo.is_empty() and not result.combo in state.book
	if result.discovered:
		state.book.append(result.combo)
		result.gold += DISCOVERY_GOLD
	result.won = []
	result.spare = 0
	var held := stock.duplicate()
	for kind in result.jokers:
		if held.get(kind, 0) < pocket(state):
			held[kind] = held.get(kind, 0) + 1
			result.won.append(kind)
		else:
			result.spare += 1
	result.gold += SPARE_GOLD * result.spare
	var before: int = state.honey
	state.honey = mini(state.honey + result.honey, LIMIT)
	result.jar = {"from": before, "to": state.honey, "goal": goal(state)}
	if state.step == TOUR and state.spins + state.free == 0:
		result.chest = _finish_tour(state, missing, rng)
		result.gold += result.chest.gold
	_fill_options(state, rng)
	return result


## Kilitlenen bölümde bir kez denenir. Çıkan joker `kinds` içinden, işe yarayanlardan gelir.
static func rescue(state: Dictionary, level: int, kinds: Array, rng: RandomNumberGenerator) -> Dictionary:
	if kinds.is_empty() or not can_rescue(state, level):
		return {}
	state.rescued = level
	var kind: String = kinds[rng.randi_range(0, kinds.size() - 1)]
	if rng.randf() < RESCUE_CHANCE:
		return {"kind": kind, "shown": [kind, kind, kind]}
	var shown: Array = Items.Jokers.KINDS.duplicate()
	for i in range(shown.size() - 1, 0, -1):
		var other := rng.randi_range(0, i)
		var kept: String = shown[i]
		shown[i] = shown[other]
		shown[other] = kept
	return {"kind": "", "shown": shown.slice(0, WINDOWS)}


static func can_rescue(state: Dictionary, level: int) -> bool:
	return level > 0 and state.rescued != level


static func _finish_tour(state: Dictionary, missing: Array, rng: RandomNumberGenerator) -> Dictionary:
	var full: bool = state.honey >= goal(state)
	var chest := {"full": full, "honey": state.honey, "goal": goal(state), "gold": chest_gold(state) if full else SMALL_CHEST, "look": "", "unlocked": ""}
	if full and not missing.is_empty():
		if state.plain_chests > 0 or rng.randf() < LOOK_CHANCE:
			chest.look = missing[rng.randi_range(0, missing.size() - 1)]
			state.plain_chests = 0
		else:
			state.plain_chests += 1
	if state.tours < Items.UNLOCKS.size():
		chest.unlocked = Items.UNLOCKS[state.tours]
	state.tours = mini(state.tours + 1, LIMIT)
	# Hedef oyuncunun makinesine göre kendini ayarlar.
	state.tier = clampi(state.tier + (1 if full else -1), 0, MOST_TIER)
	state.step = 0
	state.growth = 0
	state.parts = []
	state.bag = Items.START_BAG.duplicate()
	state.honey = SPOON * owned(state, "spoon")
	for i in 2 * owned(state, "basket"):
		state.bag.append(_pick(_pictures(state), 1, rng)[0])
	for i in owned(state, "toolbox"):
		_mount(state, _roll_parts(state, 1, rng)[0])
	return chest


# Süren tura da etki eden geliştirmeler hemen hissedilir.
static func _apply_now(state: Dictionary, id: String, rng: RandomNumberGenerator) -> void:
	match id:
		"spoon":
			state.honey += SPOON
		"basket":
			for i in 2:
				state.bag.append(_pick(_pictures(state), 1, rng)[0])
		"toolbox":
			if state.parts.size() < PART_SLOTS:
				_mount(state, _roll_parts(state, 1, rng)[0])
		"arm":
			state.spins += 1


static func _mount(state: Dictionary, part: String) -> void:
	state.parts.append(part)
	if part == "strainer":
		state.bag = state.bag.filter(func(picture): return picture != "strawberry")


static func _fill_options(state: Dictionary, rng: RandomNumberGenerator) -> void:
	if not state.options.is_empty():
		return
	var count := 3 + owned(state, "shelf")
	match next(state):
		"upgrade":
			var open := Items.UPGRADES.keys().filter(func(id): return owned(state, id) < Items.UPGRADES[id].most)
			var early := open.filter(func(id): return state.level >= Items.UPGRADES[id].level)
			var weights := {}
			for id in early if early else open:
				weights[id] = 1
			state.options = _pick(weights, count, rng)
		"picture":
			state.options = _pick(_pictures(state), count, rng)
		"part":
			state.options = _roll_parts(state, count, rng)


static func _upgrades_left(state: Dictionary) -> int:
	var left := 0
	for id in Items.UPGRADES:
		left += Items.UPGRADES[id].most - owned(state, id)
	return left


static func _pictures(state: Dictionary) -> Dictionary:
	var weights := {}
	for id in Items.unlocked(Items.PICTURES.keys(), state.tours):
		if Items.PICTURES[id].weight > 0:
			weights[id] = Items.PICTURES[id].weight
	return weights


static func _roll_parts(state: Dictionary, count: int, rng: RandomNumberGenerator) -> Array:
	var weights := {}
	for id in Items.unlocked(Items.PARTS.keys(), state.tours):
		if not id in state.parts:
			weights[id] = 1
	return _pick(weights, count, rng)


## Ağırlıklı ve tekrarsız seçim.
static func _pick(weights: Dictionary, count: int, rng: RandomNumberGenerator) -> Array:
	var left := weights.duplicate()
	var picked := []
	while picked.size() < count and not left.is_empty():
		var total := 0
		for weight in left.values():
			total += weight
		var at := rng.randi_range(1, total)
		for id in left.keys():
			at -= left[id]
			if at <= 0:
				picked.append(id)
				left.erase(id)
				break
	return picked


static func _draw(bag: Array, count: int, rng: RandomNumberGenerator) -> Array:
	var left := bag.duplicate()
	var shown := []
	for i in count:
		shown.append(left.pop_at(rng.randi_range(0, left.size() - 1)))
	return shown


# Zaten çift joker gelmişse dokunmaz.
static func _force_joker(shown: Array, rng: RandomNumberGenerator) -> void:
	for kind in Items.Jokers.KINDS:
		if shown.count(kind) > 1:
			return
	var kinds: Array = shown.filter(Items.is_joker)
	var kind: String = kinds[0] if kinds else Items.Jokers.KINDS[rng.randi_range(0, 3)]
	shown[0] = kind
	shown[1] = kind


## Kayıttan okur. Alan yoksa veya bozuksa başlangıç değeri kalır.
## `cleared`, makineden önceki kayıtlarda biten bölüm sayısıdır.
static func parse(data: Variant, cleared: int) -> Dictionary:
	var state := start()
	if not data is Dictionary:
		state.spins = mini(cleared, WELCOME_SPINS)
		return state
	for key in ["ups", "spins", "free", "honey", "growth", "tours", "dry", "rescued", "plain_chests", "level"]:
		if Codec._integer(data.get(key), 1 if key == "level" else 0, 2147483647 if key == "rescued" else LIMIT):
			state[key] = int(data[key])
	# Anlatım bir kez kendiliğinden açılır.
	if Codec._integer(data.get("guide"), 0, 1):
		state.guide = int(data.guide)
	if Codec._integer(data.get("step"), 0, TOUR):
		state.step = int(data.step)
	if Codec._integer(data.get("tier"), 0, MOST_TIER):
		state.tier = int(data.tier)
	if Codec._integer(data.get("xp"), 0, xp_needed(state.level) - 1):
		state.xp = int(data.xp)
	var upgrades: Variant = data.get("upgrades")
	for id in Items.UPGRADES:
		if upgrades is Dictionary and Codec._integer(upgrades.get(id), 1, Items.UPGRADES[id].most):
			state.upgrades[id] = int(upgrades[id])
	state.ups = mini(state.ups, _upgrades_left(state))
	var bag := _known(data.get("bag"), Items.PICTURES)
	if bag.size() > WINDOWS:
		state.bag = bag
	state.parts = _unique(_known(data.get("parts"), Items.PARTS)).slice(0, PART_SLOTS)
	state.book = _unique(_known(data.get("book"), Items.COMBOS))
	state.picks = _known(data.get("picks"), {"picture": 0, "part": 0}).slice(0, TOUR * 2)
	var table: Dictionary = {"upgrade": Items.UPGRADES, "picture": Items.PICTURES, "part": Items.PARTS}.get(next(state), {})
	state.options = _unique(_known(data.get("options"), table)).slice(0, 4)
	if state.options.is_empty():
		_fill_options(state, RandomNumberGenerator.new())
	# Çevirme kalmadan 5. bölümde duran kayıt oynanamaz, tur baştan başlar.
	if state.step == TOUR and state.spins + state.free == 0:
		state.spins = 1
	return state


static func _known(list: Variant, table: Dictionary) -> Array:
	return list.filter(func(id): return id is String and table.has(id)) if list is Array else []


static func _unique(list: Array) -> Array:
	var seen := {}
	for id in list:
		seen[id] = true
	return seen.keys()
