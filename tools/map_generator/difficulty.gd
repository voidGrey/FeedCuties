extends RefCounted

## Bölümü iki yapay oyuncuya oynatarak zorluğu ölçer. Kurallar LevelSession'dan gelir.
## Rastgele oyuncu seçilebilir kutulardan birini kura ile alır. Dikkatli oyuncu, ön sırada
## hedefleri en çok açılmış kutuyu seçer ama ilerisini hesaplamaz.
const Codec := preload("res://src/core/level_json.gd")
const Data := preload("res://src/core/level_data.gd")
const Outcome := preload("res://src/core/level_outcome.gd")
const GAME_SETTINGS := preload("res://config/game_settings.tres")
const PLAYS := 60

## Zorluk adına göre kazanma yüzdesi aralıkları: rastgele en az, en çok, dikkatli en az, en çok.
const GOALS := {
	"Easy": [15, 40, 90, 100],
	"Normal": [4, 18, 75, 100],
	"Hard": [0, 6, 35, 100],
	"Extreme": [0, 2, 5, 90],
}
## Oyun ekranında tahtanın kenarı ve slotla tahta arasındaki yol, 360 piksellik ekranda.
const BOARD_PIXELS := 310.0
const SLOT_PIXELS := 90.0
const PIXELS_PER_STEP := 90.0
const THINK_SECONDS := 1.0
## Oyun sahnesindeki aynı adlı sabitlerle eşit tutulur. Sahne burada yüklenmez.
const CARRIER_STEP_SECONDS := 0.35
const FLIGHT_SECONDS := 0.32


## Yüzdeler ve kaybedilen oyunlarda toplanabilen kaynak payı.
## `tick`, biten oyun payını 0–1 arasında alır ve iş parçacığından çağrılır.
static func measure(doc: Dictionary, plays := PLAYS, job: RefCounted = null, tick := Callable()) -> Dictionary:
	var level := Codec.to_level(doc)
	var results := []
	results.resize(plays * 2)
	# Her iş parçacığı kendi sıradaki oyunlarını oynar. Tohum oyuna bağlıdır, sonuç çekirdek sayısına değil.
	var workers := clampi(OS.get_processor_count(), 1, 8)
	var threads: Array[Thread] = []
	for worker in workers:
		var thread := Thread.new()
		thread.start(func():
			for index in range(worker, results.size(), workers):
				if job and job.cancelled():
					return
				if worker == 0 and tick.is_valid():
					tick.call(float(index) / results.size())
				results[index] = _play(level, index % 2 == 1, index + 1))
		threads.append(thread)
	for thread in threads:
		thread.wait_to_finish()
	var wins := [0, 0]
	var stuck := 0.0
	for index in results.size():
		if results[index] == null:
			return {}
		if results[index] >= 1.0:
			wins[index % 2] += 1
		elif index % 2 == 0:
			stuck += results[index]
	var lost: int = plays - wins[0]
	return {"random": roundi(100.0 * wins[0] / plays), "careful": roundi(100.0 * wins[1] / plays),
		"stuck_at": roundi(100.0 * stuck / lost) if lost else 100, "plays": plays}


## Aralığın dışında kalan toplam yüzde. Sıfır, hedefin tuttuğunu gösterir.
static func miss(measured: Dictionary, goal: Array) -> int:
	return _outside(measured.random, goal[0], goal[1]) + _outside(measured.careful, goal[2], goal[3])


static func _outside(value: int, low: int, high: int) -> int:
	return maxi(maxi(low - value, value - high), 0)


## Ölçüme uyan en kolay zorluk adı.
static func rating(measured: Dictionary) -> String:
	for caption in GOALS:
		if measured.random >= GOALS[caption][0] and measured.careful >= GOALS[caption][2]:
			return caption
	return GOALS.keys().back()


## Rastgele oyuncunun sık kazandığı bölüm hiçbir seçeneğe girmez.
static func too_easy(measured: Dictionary) -> bool:
	return measured.random > GOALS.Easy[1]


# Toplanan kaynak payını döndürür. Kazanılan oyun tam 1 verir.
static func _play(level: Dictionary, careful: bool, seed: int) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var session := Data.create_session(level)
	var total := session.remaining()
	while session.outcome == Outcome.Result.CONTINUE:
		if not session.select_column(_choose(session, careful, rng)):
			break
		while not session.carriers.is_empty():
			var id: int = session.carriers[0].id
			session.depart(id)
			session.collect_source(id)
			session.deliver_to_pit(id)
	if session.outcome == Outcome.Result.WIN:
		return 1.0
	return minf(1.0 - float(session.remaining()) / total, 0.999)


## Oyunda arılar kayıttaki sırayla varmaz. Sıra, varışlar karışınca da her oyunda kazandırıyor mu?
static func survives_arrivals(doc: Dictionary, order: Array, plays: int, job: RefCounted = null) -> bool:
	var level := Codec.to_level(doc)
	if plays <= 1:
		return plays <= 0 or _check_arrivals(level, order, 0, 1, 1, job)
	var workers := mini(plays, clampi(OS.get_processor_count(), 1, 8))
	var results := []
	results.resize(workers)
	# Her işçi ayrı oturum ve sonuç hücresi kullanır. Tohum deneme numarasına bağlıdır.
	var run := func(worker: int):
		results[worker] = _check_arrivals(level, order, worker, plays, workers, job)
	var group := WorkerThreadPool.add_group_task(run, workers, workers)
	WorkerThreadPool.wait_for_group_task_completion(group)
	return results.all(func(ok): return ok == true)


static func _check_arrivals(level: Dictionary, order: Array, first: int, plays: int, stride: int, job: RefCounted) -> bool:
	var rng := RandomNumberGenerator.new()
	for play in range(first, plays, stride):
		rng.seed = play + 1
		var session := Data.create_session(level)
		for column in order:
			if (job and job.cancelled()) or not session.select_column(column):
				return false
			while not session.carriers.is_empty():
				var carrier: Dictionary = session.carriers[rng.randi_range(0, session.carriers.size() - 1)]
				if not carrier.has("color"):
					session.depart(carrier.id)
				elif not carrier.get("loaded", false):
					session.collect_source(carrier.id)
				else:
					session.deliver_to_pit(carrier.id)
		if session.outcome != Outcome.Result.WIN:
			return false
	return true


static func _choose(session: LevelSession, careful: bool, rng: RandomNumberGenerator) -> int:
	var available := session.available_counts() if careful else {}
	var best := []
	var highest := -1.0
	for column in session.boxes.columns.size():
		var pair := session.boxes.selection(column)
		# Bağlı çift tek seçenektir.
		if pair.is_empty() or pair[0] != column:
			continue
		var score := 0.0
		if careful:
			var bees := 0
			for end in pair:
				var box: Dictionary = session.boxes.columns[end][0]
				bees += box.remaining
				score += mini(box.remaining, available.get(box.color, 0))
			score /= bees
		if score > highest:
			highest = score
			best = []
		if is_equal_approx(score, highest):
			best.append(column)
	return -1 if best.is_empty() else best[rng.randi_range(0, best.size() - 1)]


## Doğrulanmış sıra, slot boşaldıkça oynanırsa hızlandırmasız kaç saniye sürer?
static func seconds(doc: Dictionary, order: Array, preview: Dictionary) -> float:
	var session := Data.create_session(preview)
	var step := BOARD_PIXELS / maxi(doc.cells.size() + 1, doc.cells[0].size()) / PIXELS_PER_STEP * CARRIER_STEP_SECONDS
	var approach := SLOT_PIXELS / PIXELS_PER_STEP * CARRIER_STEP_SECONDS
	var spawn: float = GAME_SETTINGS.spawn_ms / 1000.0
	var now := 0.0
	var next_pick := THINK_SECONDS
	var next := 0
	var free_at := {}
	var arrivals := {}
	while session.outcome == Outcome.Result.CONTINUE:
		for carrier in session.carriers:
			if arrivals.has(carrier.id):
				continue
			var slot: int = carrier.slot
			var leave := maxf(now, free_at.get(slot, 0.0))
			free_at[slot] = leave + spawn
			arrivals[carrier.id] = [leave, leave + approach + session.distance_to(carrier.source, slot) * step]
		var event := INF
		var id := -1
		for carrier in session.carriers:
			var at: float = arrivals[carrier.id][1 if carrier.has("color") else 0]
			if at < event:
				event = at
				id = carrier.id
		if next < order.size() and not session.boxes.selection(order[next]).is_empty() and (next_pick <= event or id < 0):
			now = maxf(now, next_pick)
			session.select_column(order[next])
			for slot in session.boxes.entered:
				free_at[slot] = now + FLIGHT_SECONDS
			next += 1
			next_pick = now + THINK_SECONDS
			continue
		if id < 0:
			break
		now = event
		if session.carriers.any(func(carrier): return carrier.id == id and carrier.has("color")):
			session.collect_source(id)
			session.deliver_to_pit(id)
			arrivals.erase(id)
		else:
			var full := session.boxes.slots.count(null)
			session.depart(id)
			if session.boxes.slots.count(null) > full:
				next_pick = maxf(next_pick, now + THINK_SECONDS)
	return now + approach
