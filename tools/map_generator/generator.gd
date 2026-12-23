extends RefCounted

const Codec := preload("res://src/core/level_json.gd")
const Data := preload("res://src/core/level_data.gd")
const Outcome := preload("res://src/core/level_outcome.gd")
const SpecialBlockRules := preload("res://src/core/special_block_rules.gd")
const BoardRules := preload("res://src/core/board_rules.gd")
const MachineRules := preload("res://src/core/machine_rules.gd")
const BoxSizes := preload("res://tools/map_generator/box_sizes.gd")
const Difficulty := preload("res://tools/map_generator/difficulty.gd")
const TrapLayout := preload("res://tools/map_generator/trap_layout.gd")
const MapObjects := preload("res://tools/map_generator/map_objects.gd")
const SpecialPresets := preload("res://tools/map_generator/special_presets.gd")
enum Sampling { LANCZOS, POINT, DOMINANT, BOX, TRILINEAR, OUTLINE }

## Doğrulamanın en az bakacağı durum sayısı. Deneme sayısı büyük bölümlerde bu sınırı yükseltir.
var search_states := 1000
## Sınıra takılan aramayı yinelerken durum sınırını büyütür.
var search_depth := 1

signal progress(stage: String, done: int, total: int)
## İşin bütünü: biten pay (0–1), bulunan ve istenen çözüm sayısı. Pay, en uzun olası işe göredir.
signal overall(fraction: float, found: int, needed: int)

## Çözüm sayısı hedefi. İlerleme bildirimi için tutulur.
var needed := 1
## Dizilimler ölçülürken iç adımlar günlüğü doldurmasın.
var quiet := false
## Toplam işte ağaç aramasının veya dizilim denemelerinin ve ardından çözüm aramasının payı.
const SOLVE_SHARE := 0.6
const ORDER_SHARE := 0.3
## Bir kutu dağılımında denenecek özel yerleşim sayısı.
const PLACEMENTS := 6
const PLACEMENT_STATES := 150
## Hazır ayarın istediği türlerden biri düşmezse dağıtımın yineleneceği üst sınır.
const REDRAWS := 12
## Üretilen sıranın farklı varış sıralarıyla denenme sayısı.
const ARRIVALS := 16

var _lock := Mutex.new()
var _cancelled := false


func cancel() -> void:
	_lock.lock()
	_cancelled = true
	_lock.unlock()


func cancelled() -> bool:
	_lock.lock()
	var result := _cancelled
	_lock.unlock()
	return result

var rng := RandomNumberGenerator.new()


static func _cut_background(image: Image, tolerance: int, border: int, job: RefCounted, sampling: int) -> Image:
	# Tam çözünürlüklü fotoğraflarda tarama maliyetini sınırla.
	var ratio := 768.0 / maxi(image.get_width(), image.get_height())
	if ratio < 1.0:
		var filter := Image.INTERPOLATE_BILINEAR if sampling == Sampling.LANCZOS else Image.INTERPOLATE_NEAREST
		image.resize(maxi(1, roundi(image.get_width() * ratio)), maxi(1, roundi(image.get_height() * ratio)), filter)
	var w := image.get_width()
	var h := image.get_height()
	var edge := PackedInt32Array()
	for x in w:
		edge.append(x)
		edge.append((h - 1) * w + x)
	for y in range(1, h - 1):
		edge.append(y * w)
		edge.append(y * w + w - 1)
	var counts := {}
	var best := 0
	var background := Color.BLACK
	for index in edge:
		var c := image.get_pixel(index % w, index / w)
		if c.a < 0.95:
			continue
		var key := c.to_rgba32() & 0xf0f0f000
		counts[key] = counts.get(key, 0) + 1
		if counts[key] > best:
			best = counts[key]
			background = c
	# Saydam veya karmaşık kenarlarda resmi olduğu gibi bırak.
	if best < edge.size() * border / 100.0:
		return image
	var visited := PackedByteArray()
	visited.resize(w * h)
	var threshold := tolerance / 255.0
	var cursor := 0
	while cursor < edge.size():
		if job and cursor % 8192 == 0:
			if job.cancelled():
				return image
			job.progress.emit("Arka plan ayrılıyor", cursor, w * h * 2)
		var index := edge[cursor]
		cursor += 1
		if visited[index]:
			continue
		visited[index] = 1
		var x := index % w
		var y := index / w
		var c := image.get_pixel(x, y)
		if maxf(absf(c.r - background.r), maxf(absf(c.g - background.g), absf(c.b - background.b))) > threshold:
			continue
		image.set_pixel(x, y, Color.TRANSPARENT)
		if x > 0 and not visited[index - 1]:
			edge.append(index - 1)
		if x + 1 < w and not visited[index + 1]:
			edge.append(index + 1)
		if y > 0 and not visited[index - w]:
			edge.append(index - w)
		if y + 1 < h and not visited[index + w]:
			edge.append(index + w)
	return image


static func _sample_regions(image: Image, target: Vector2i, sampling: int, job: RefCounted) -> Image:
	if target.x >= image.get_width() and target.y >= image.get_height():
		image.resize(target.x, target.y, Image.INTERPOLATE_NEAREST)
		return image
	var result := Image.create(target.x, target.y, false, Image.FORMAT_RGBA8)
	var step := Vector2(image.get_size()) / Vector2(target)
	for y in target.y:
		if job:
			if job.cancelled():
				return null
			job.progress.emit("Hücre alanları örnekleniyor", y, target.y)
		var top := roundi(y * step.y)
		var bottom := roundi((y + 1) * step.y)
		for x in target.x:
			var left := roundi(x * step.x)
			var right := roundi((x + 1) * step.x)
			var area := (right - left) * (bottom - top)
			var sum := Vector3.ZERO
			var counts := {}
			var best := 0.0
			var chosen := Color.TRANSPARENT
			var alpha := 0.0
			for sy in range(top, bottom):
				if job and sy % 128 == 0 and job.cancelled():
					return null
				for sx in range(left, right):
					var c := image.get_pixel(sx, sy)
					if c.a == 0:
						continue
					alpha += c.a
					if sampling == Sampling.BOX:
						sum += Vector3(c.r, c.g, c.b) * c.a
						continue
					# Yakın tonlar birlikte oy verir. Saydamlık hücredeki kaplama oranıdır.
					var key := c.to_rgba32() & 0xf0f0f000
					counts[key] = counts.get(key, 0.0) + c.a
					var score: float = counts[key]
					# Ufak koyu lekeleri büyütmeden, alanın en az beşte birini kaplayan çizgileri güçlendir.
					if sampling == Sampling.OUTLINE and score >= area * 0.2:
						score *= 1.0 + 2.5 * (1.0 - smoothstep(0.0, 0.5, c.get_luminance()))
					if score > best:
						best = score
						chosen = c
			if sampling == Sampling.BOX and alpha > 0:
				sum /= alpha
				chosen = Color(sum.x, sum.y, sum.z)
			chosen.a = alpha / area
			result.set_pixel(x, y, chosen)
	return result


static func pixelize(source: Image, side: int, limit: int, tolerance := -1, options := {}, job: RefCounted = null) -> Dictionary:
	var sampling := int(options.get("sampling", Sampling.LANCZOS))
	var image := source.duplicate() as Image
	image.convert(Image.FORMAT_RGBA8)
	if tolerance >= 0 and image.detect_alpha() == Image.ALPHA_NONE:
		image = _cut_background(image, tolerance, options.get("border", 55), job, sampling)
	if options.get("trim", tolerance >= 0):
		var bounds := image.get_used_rect()
		if not bounds.has_area():
			return {}
		image = image.get_region(bounds)
	var padding := int(options.get("padding", 0))
	if padding < 0 or side <= 2 * padding:
		return {}
	var scale := float(side - 2 * padding) / maxi(image.get_width(), image.get_height())
	var target := Vector2i(maxi(1, roundi(image.get_width() * scale)), maxi(1, roundi(image.get_height() * scale)))
	match sampling:
		Sampling.LANCZOS, Sampling.TRILINEAR:
			image.premultiply_alpha()
			image.resize(target.x, target.y, Image.INTERPOLATE_LANCZOS if sampling == Sampling.LANCZOS else Image.INTERPOLATE_TRILINEAR)
		Sampling.POINT:
			image.resize(target.x, target.y, Image.INTERPOLATE_NEAREST)
		Sampling.DOMINANT, Sampling.BOX, Sampling.OUTLINE:
			image = _sample_regions(image, target, sampling, job)
			if not image:
				return {}
		_:
			return {}
	var offset := Vector2i(padding, padding)
	var dimensions := image.get_size() + offset * 2
	var saturation := float(options.get("saturation", 100)) / 100.0
	var contrast := float(options.get("contrast", 100)) / 100.0
	var brightness := float(options.get("brightness", 0)) / 200.0
	var warmth := float(options.get("warmth", 0)) / 400.0
	var shadows := float(options.get("shadows", 0)) / 200.0
	var highlights := float(options.get("highlights", 0)) / 200.0
	var tint := Vector3(warmth, 0, -warmth)
	var colors := []
	var positions := []
	var cells := []
	for y in dimensions.y:
		if job and job.cancelled():
			return {}
		var row := []
		row.resize(dimensions.x)
		row.fill(-1)
		cells.append(row)
	for y in image.get_height():
		if job and y % 32 == 0:
			if job.cancelled():
				return {}
			job.progress.emit("Hücreler örnekleniyor", y, image.get_height())
		for x in image.get_width():
			var c := image.get_pixel(x, y)
			if c.a > 0 and c.a >= options.get("alpha", 45) / 100.0:
				var rgb := Vector3(c.r, c.g, c.b)
				if sampling == Sampling.LANCZOS or sampling == Sampling.TRILINEAR:
					rgb /= c.a
				if saturation != 1.0 or contrast != 1.0 or brightness or warmth or shadows or highlights:
					var gray := rgb.dot(Vector3(0.2126, 0.7152, 0.0722))
					rgb = (Vector3.ONE * gray).lerp(rgb, saturation)
					var lift := brightness + shadows * (1.0 - smoothstep(0.0, 0.6, gray))
					lift += highlights * smoothstep(0.4, 1.0, gray)
					rgb = (rgb * contrast + Vector3.ONE * (0.5 - 0.5 * contrast + lift) + tint).clampf(0.0, 1.0)
				colors.append(rgb)
				positions.append(Vector2i(x, y) + offset)
	if colors.is_empty():
		return {}
	# En uzak rengi ekle, ardından kümeleri ortalamalarına taşı.
	limit = mini(limit, colors.size())
	var threshold := pow(options.get("merge", 15) / 100.0, 2)
	var centers := [colors[0]]
	var refining := 0
	for iteration in limit + 5:
		if job:
			job.progress.emit("Renk paleti hesaplanıyor", iteration + 1, limit + 5)
		var sums := []
		var counts := []
		sums.resize(centers.size())
		counts.resize(centers.size())
		sums.fill(Vector3.ZERO)
		counts.fill(0)
		var farthest := 0
		var spread := 0.0
		for i in colors.size():
			if job and i % 128 == 0 and job.cancelled():
				return {}
			var best := 0
			var distance := INF
			for k in centers.size():
				var d: float = colors[i].distance_squared_to(centers[k])
				if d < distance:
					distance = d
					best = k
			sums[best] += colors[i]
			counts[best] += 1
			var pos: Vector2i = positions[i]
			cells[pos.y][pos.x] = best
			if distance > spread:
				spread = distance
				farthest = i
		if centers.size() < limit and spread > threshold and iteration < limit and not centers.has(colors[farthest]):
			centers.append(colors[farthest])
		else:
			for k in centers.size():
				if counts[k]:
					centers[k] = sums[k] / counts[k]
			refining += 1
			if refining >= 5:
				break
	var palette := []
	for c in centers:
		palette.append(Color(c.x, c.y, c.z).to_html(false))
	return {"cells": cells, "palette": palette}


# Tek tek oynanabilen bir sıra kur. Kutu boyları baştan bellidir. Hedefleri açık kutu önce
# gelir. Yoksa kutu slotta bekler ve sonraki kutular yolunu açar.
func _build(doc: Dictionary, options: Dictionary) -> Array:
	doc.columns = []
	for i in options.columns:
		doc.columns.append([])
	var level := Data.create_session(Codec.to_level(doc))
	var order := []
	var steps := []
	var previous := -1
	var assigned := 0
	var piles := BoxSizes.piles(doc, options.get("min_units", ceili(options.units * 0.5)), options.units, rng)
	var total: int = piles.values().reduce(func(sum, pile): return sum + pile.size(), 0)
	while level.outcome != Outcome.Result.WIN:
		if cancelled():
			return []
		if not quiet:
			progress.emit("Kaynaklar kutulara dağıtılıyor", assigned, total)
		var available := level.available_counts()
		var open := available.duplicate()
		var extra := level.refill_counts()
		for color in extra:
			open[color] += extra[color]
		var pick := BoxSizes.next(piles, open, rng)
		if pick.is_empty():
			return []
		var color: String = pick.color
		var size: int = pick.size
		var col := rng.randi_range(0, options.columns - 1)
		if previous >= 0 and rng.randf() < options.cover / 100.0:
			col = previous
		else:
			for i in options.columns:
				if doc.columns[i].size() < doc.columns[col].size():
					col = i
		previous = col
		steps.append({"row": doc.columns[col].size(), "color": color, "open": open, "size": size})
		doc.columns[col].append({"color": int(color), "remaining": size})
		order.append(col)
		level.boxes.columns[col].append({"color": color, "remaining": size})
		for hammer in doc.get("hammers", []):
			if hammer.column == col and hammer.row == doc.columns[col].size():
				level.boxes.columns[col].append(BoardRules.item(hammer.target))
		assigned += 1
		if not level.select_column(col) or not _settle(level, self):
			return []
	for hammer in doc.get("hammers", []):
		if hammer.row > doc.columns[hammer.column].size():
			return []
	if options.get("traps", 0) > 0:
		order = _spread(doc, options, order, steps)
	if options.get("shuffle", 0) > 0 and doc.slots > 1:
		return _mix(doc, options, order, steps)
	return order


# Aynı seçim sırasını tuzak oranına göre başka sütunlara dağıt.
func _spread(doc: Dictionary, options: Dictionary, order: Array, steps: Array) -> Array:
	var original: Array = doc.columns
	var spread := TrapLayout.arrange(steps, order, options.columns, options.traps, rng)
	doc.columns = range(options.columns).map(func(_i): return [])
	for i in spread.size():
		doc.columns[spread[i]].append({"color": int(steps[i].color), "remaining": steps[i].size})
	if not doc.get("hammers", []).is_empty() and (doc.hammers.any(func(hammer): return hammer.row > doc.columns[hammer.column].size()) or not wins(doc, spread, self)):
		# Sabit çekiçler bu dağılımda zamanında öne gelmiyor.
		doc.columns = original
		return order
	var rows := {}
	for i in spread.size():
		steps[i].row = rows.get(spread[i], 0)
		rows[spread[i]] = steps[i].row + 1
	return spread


# Bir kutuyu kendi sütununda öne çek. Aradaki seçimler özgün sırada
# ilerlerken diğer sütunlar bekleyen rengin yolunu açabilir.
func _mix(doc: Dictionary, options: Dictionary, order: Array, steps: Array) -> Array:
	var original: Array = doc.columns.duplicate(true)
	var mixed := order.duplicate()
	var start := 0
	var moved := 0
	var priorities := {}
	for color in options.get("priority_colors", []):
		priorities[str(color)] = true
	while start < order.size() - 1:
		if cancelled():
			return []
		if rng.randf() >= options.shuffle / 100.0:
			start += 1
			continue
		var rows := {}
		var choices := []
		var preferred := []
		var blocked := []
		var partial := []
		var other_column := []
		for j in range(start, mini(order.size(), start + options.lookahead + 1)):
			var col: int = order[j]
			if not rows.has(col):
				rows[col] = j
				continue
			var first: int = rows[col]
			if steps[j].color == steps[first].color or steps[j].color == steps[start].color:
				continue
			choices.append(j)
			if steps[j].color in priorities:
				preferred.append(j)
			var accessible: int = steps[start].open.get(steps[j].color, 0)
			if accessible == 0:
				blocked.append(j)
				if col != order[start]:
					other_column.append(j)
			elif accessible < steps[j].size:
				partial.append(j)
		if choices.is_empty():
			start += 1
			continue
		var pool := choices
		if not preferred.is_empty():
			pool = preferred
		elif rng.randf() < options.get("blocked_bias", 80) / 100.0:
			for group in [other_column, blocked, partial]:
				if not group.is_empty():
					pool = group
					break
		var index: int = pool[rng.randi_range(0, pool.size() - 1)]
		var column: int = order[index]
		var queue: Array = doc.columns[column]
		var box: Dictionary = queue.pop_at(steps[index].row)
		queue.insert(steps[rows[column]].row, box)
		mixed.remove_at(index)
		mixed.insert(start, column)
		moved += 1
		start = index + 1
	if moved == 0 or wins(doc, mixed, self):
		return mixed
	# Başka bir hedef sırası kilitlenmeye yol açarsa geçerli dizilimi koru.
	doc.columns = original
	return order


static func _settle(level: LevelSession, job: RefCounted, recording := false) -> bool:
	while not level.carriers.is_empty():
		if job and job.cancelled():
			return false
		var id: int = level.carriers[0].id
		if recording:
			var carrier: Dictionary = level.carriers[0]
			var targets: Dictionary = level.boxes.slots[carrier.slot].recorded_targets
			targets[carrier.source] = targets.get(carrier.source, 0) + 1
		if not level.depart(id) or not level.collect_source(id) or not level.deliver_to_pit(id):
			return false
	return true


static func wins(doc: Dictionary, order: Array, job: RefCounted = null, preview: Dictionary = {}) -> bool:
	var recording := not preview.is_empty()
	var level := Data.create_session(preview if recording else Codec.to_level(doc))
	var next_box := {}
	var step := 0
	for col in order:
		if job:
			if job.cancelled():
				return false
			if not job.quiet:
				job.progress.emit("Seçim sırası sınanıyor", step, order.size())
		step += 1
		if not level.select_column(col):
			return false
		if recording:
			# Gerçek giriş sırası bağlı kutuları ve yığından çıkan kutuları da kapsar.
			for slot in level.boxes.entered:
				var column: int = level.boxes.entered[slot]
				var row: int = next_box.get(column, 0)
				while preview.columns[column][row].get("special_type") == "hammer":
					row += 1
				var targets := {}
				level.boxes.slots[slot].recorded_targets = targets
				preview.columns[column][row].replay_targets = targets
				next_box[column] = row + 1
		if not _settle(level, job, recording):
			return false
	return level.outcome == Outcome.Result.WIN


## Tek tek seçimle ulaşılabilen durumları dener. `order` boş ve `proven` true ise
## bütün sıralar kilitlenir. `proven` false ise arama `limit` durumda kesilmiştir.
static func solve(doc: Dictionary, limit: int, job: RefCounted = null) -> Dictionary:
	var start := Data.create_session(Codec.to_level(doc))
	var pending := []
	var seen := {start.state_key(): true}
	_push_moves(pending, start, [])
	while not pending.is_empty():
		if job:
			if job.cancelled():
				return {"order": [], "proven": false, "states": seen.size()}
			if not job.quiet:
				job.progress.emit("Seçim ağacı aranıyor", seen.size(), limit)
				job.overall.emit(SOLVE_SHARE * seen.size() / limit, 0, job.needed)
		var move: Dictionary = pending.pop_back()
		var level: LevelSession = move.level.branch()
		var order: Array = move.order + [move.column]
		if not level.select_column(move.column) or not _settle(level, job):
			return {"order": [], "proven": false, "states": seen.size()}
		if level.outcome == Outcome.Result.WIN:
			return {"order": order, "proven": false, "states": seen.size()}
		var key := level.state_key()
		if seen.has(key):
			continue
		if seen.size() >= limit:
			return {"order": [], "proven": false, "states": seen.size()}
		seen[key] = true
		_push_moves(pending, level, order)
	return {"order": [], "proven": true, "states": seen.size()}


# Son eklenen hamle önce denenir. Kaynağı hazır olan kutular sona konur.
static func _push_moves(pending: Array, level: LevelSession, order: Array) -> void:
	if level.outcome != Outcome.Result.CONTINUE:
		return
	var available := level.available_counts()
	var ready := []
	for column in level.boxes.columns.size():
		var selected := level.boxes.selection(column)
		# Bağlı çift tek hamledir.
		if selected.is_empty() or selected[0] != column:
			continue
		var move := {"level": level, "order": order, "column": column}
		if selected.all(func(ci): return available.get(level.boxes.columns[ci][0].color, 0) >= level.boxes.columns[ci][0].remaining):
			ready.append(move)
		else:
			pending.append(move)
	pending.append_array(ready)


## Önceki tek kutuluk sırayı, iki ucun da öne geldiği hamlelere indir.
static func _pair_order(columns: Array, order: Array) -> Array:
	var rows := {}
	var seen := {}
	var result := []
	for col in order:
		var row: int = rows.get(col, 0)
		if row >= columns[col].size():
			return order
		rows[col] = row + 1
		var box: Dictionary = columns[col][row]
		if box.has("pair_id") and not seen.has(box.pair_id):
			seen[box.pair_id] = true
			continue
		result.append(col)
	return result


func _measure(doc: Dictionary) -> Dictionary:
	var order: Array = doc.solutions[0]
	var preview := Codec.to_level(doc)
	if not wins(doc, order, self, preview):
		return {}
	var start := SOLVE_SHARE + ORDER_SHARE
	var result := Difficulty.measure(doc, Difficulty.PLAYS, self, func(part):
		overall.emit(lerpf(start, 1.0, part), doc.solutions.size(), needed))
	if not result.is_empty():
		result.seconds = roundi(Difficulty.seconds(doc, order, preview))
	return result


## Kutuları, özel türleri ve harita nesnelerini bir kez dağıtır. Çözülemeyen dağıtımda `order` boştur.
func _lay_out(doc: Dictionary, options: Dictionary, pinned: Dictionary) -> Dictionary:
	var special: bool = not options.get("special_types", []).is_empty()
	for key in pinned:
		doc[key] = pinned[key].duplicate(true)
	var held := MapObjects.begin(doc, options, rng)
	var order := _build(doc, options)
	if order.is_empty() or (not special and held.is_empty()):
		return {"order": order}
	var plain: Array = doc.columns
	var before := {"boards": doc.boards, "hammers": doc.hammers}
	var config: Dictionary = options.get("special_blocks", {}).get("board", {})
	# Bağlı kutular ve kilitler sırayı bozabilir. Aynı kutularda başka yerleşimleri de dene.
	for i in PLACEMENTS:
		if cancelled():
			break
		for key in before:
			doc[key] = before[key].duplicate(true)
		doc.columns = plain
		var next := order
		if special:
			for draw in REDRAWS:
				doc.columns = SpecialBlockRules.apply(plain, options, options.special_types, rng.randi(), doc.cells, doc.hammers)
				if SpecialPresets.complete(options.get("special_blocks", {}), doc.columns):
					break
			if doc.columns.is_empty():
				return {"generation_error": "Elle sabitlenen özel blok yerleşimi aynı kutuya uymuyor, çakışıyor veya çözümü geçersiz kılıyor."}
			next = _pair_order(doc.columns, order)
			if not wins(doc, next, self):
				# Bağlı uçlar aynı anda öne gelmiyor olabilir. Kısa bir aramayla başka sıra bul.
				var noisy := not quiet
				quiet = true
				next = solve(doc, PLACEMENT_STATES, self).order
				quiet = not noisy
				if next.is_empty():
					continue
		if MapObjects.place(doc, held, config, next, rng) \
				and MachineRules.problem(doc.cells, doc.palette.size(), doc.machines, doc.boards, doc.columns).is_empty() \
				and wins(doc, next, self):
			return {"order": next}
	return {"order": []}


## Dizilimleri ölçer, kazanma oranı hedefe en yakın olanı belgeye koyar. Tuzak payını
## her ölçümden sonra hedefe doğru kaydırır. Hazır ayarın doldurduğu özel türleri de azaltıp çoğaltır.
func _closest(doc: Dictionary, options: Dictionary, pinned: Dictionary, goal: Array) -> Dictionary:
	var best := {}
	var least := 1000
	var tuned := options.duplicate()
	var total: int = options.get("layouts", 10)
	var flexible := SpecialPresets.is_auto(options.get("special_blocks", {}))
	for i in total:
		if cancelled() or least == 0:
			break
		if i == 0:
			progress.emit("Zorluğa uygun dizilim aranıyor", 0, 0)
		overall.emit(SOLVE_SHARE * i / total, int(not best.is_empty()), needed)
		var layout := _lay_out(doc, tuned, pinned)
		if layout.has("generation_error"):
			return layout
		if layout.order.is_empty():
			if flexible:
				tuned.special_blocks = SpecialPresets.scaled(tuned.special_blocks, 0.75)
			continue
		var found := int(not best.is_empty())
		var measured := Difficulty.measure(doc, 30, self, func(part):
			overall.emit(SOLVE_SHARE * (i + part) / total, found, needed))
		if measured.is_empty():
			break
		progress.emit("Dizilim %d / %d  ·  rastgele %%%d, dikkatli %%%d kazandı" % [i + 1, total, measured.random, measured.careful], 0, 0)
		var miss := Difficulty.miss(measured, goal)
		if miss < least and Difficulty.survives_arrivals(doc, layout.order, ARRIVALS, self):
			least = miss
			best = {"order": layout.order, "columns": doc.columns}
			if flexible:
				best.special_blocks = tuned.special_blocks
			for key in pinned:
				best[key] = doc[key]
		if measured.random > goal[1] or measured.careful > goal[3]:
			# Tuzaklar yetmediğinde sıranın kendisi de bekleyen kutu istemeli.
			if tuned.traps >= 100:
				tuned.shuffle = mini(90, tuned.get("shuffle", 0) + 15)
				if flexible:
					tuned.special_blocks = SpecialPresets.scaled(tuned.special_blocks, 1.25)
			tuned.traps = mini(100, tuned.traps + 8)
		elif measured.random < goal[0] or measured.careful < goal[2]:
			tuned.traps = maxi(0, tuned.traps - 8)
			tuned.shuffle = maxi(0, tuned.get("shuffle", 0) - 15)
			if flexible:
				tuned.special_blocks = SpecialPresets.scaled(tuned.special_blocks, 0.75)
	for key in best:
		if key != "order":
			doc[key] = best[key]
	return best


func generate(doc: Dictionary, options: Dictionary, rebuild: bool) -> Dictionary:
	if rebuild and not Codec._integer(options.get("min_units", 1), 1, options.get("units", 0)):
		return {}
	if options.get("seed", 0) > 0:
		rng.seed = options.seed
	elif options.has("seed"):
		rng.randomize()
	var has_special_types: bool = options.get("special_types", []) is Array and not options.get("special_types", []).is_empty()
	var boards: Array = doc.get("boards", [])
	var hammers: Array = doc.get("hammers", [])
	var issue := BoardRules.problem(doc.cells, boards, hammers, null if rebuild else doc.columns)
	if rebuild and issue.is_empty() and hammers.any(func(hammer): return hammer.column >= options.columns):
		issue = "Bir çekiç var olmayan sütunda duruyor."
	var machines: Array = doc.get("machines", [])
	if issue.is_empty():
		issue = MachineRules.problem(doc.cells, doc.palette.size(), machines, boards)
	if not issue.is_empty():
		return {"generation_error": issue}
	# Görünen düzen doğrulanırken otomatik yerleşimler yeniden dağıtılmaz.
	if has_special_types and not rebuild and not options.get("keep_layout", false):
		doc.columns = SpecialBlockRules.apply(doc.columns, options, options.special_types, rng.randi(), doc.cells, hammers)
		if doc.columns.is_empty():
			return {"generation_error": "Elle sabitlenen özel blok yerleşimi artık aynı kutuya uymuyor veya tür sınırı aşılıyor."}
	needed = options.minimum
	quiet = false
	var pinned := {"boards": boards, "hammers": hammers, "machines": machines}
	var solutions := []
	var base := []
	if not rebuild:
		var box_count := 0
		for column in doc.columns:
			box_count += column.size()
		for order in doc.get("solutions", []):
			if cancelled():
				return {}
			if order is Array and order.all(func(v): return Codec._integer(v, 0, doc.columns.size() - 1)):
				var indices: Array = order.map(func(v): return int(v))
				if indices.size() == box_count:
					indices = _pair_order(doc.columns, indices)
				if not solutions.has(indices) and wins(doc, indices, self):
					solutions.append(indices)
					base = indices
					if solutions.size() >= options.minimum:
						break
	var searched := 0
	if not rebuild and solutions.is_empty():
		for board in boards:
			var missing: int = board.hp - hammers.filter(func(hammer): return hammer.target == board.id).size()
			if missing > 0 and board.cells.any(func(pair): return doc.cells[pair[1]][pair[0]] >= 0):
				return {"generation_error": "Tahta %d için %d çekiç eksik. Altındaki kaynaklar toplanamaz." % [board.id, missing]}
		var count: int = doc.columns.reduce(func(sum, column): return sum + column.size(), 0)
		var found := solve(doc, maxi(search_states, options.attempts * count) * search_depth, self)
		if cancelled():
			return {}
		if found.proven:
			return {"generation_error": "Bölümün çözümü yok. Tek tek seçimle ulaşılan %d durumun tamamı kilitleniyor." % found.states}
		if not found.order.is_empty():
			solutions.append(found.order)
			base = found.order
		searched = found.states
	var goal: Array = options.get("goal", [])
	if rebuild and not goal.is_empty():
		quiet = true
		var closest := _closest(doc, options, pinned, goal)
		if closest.has("generation_error"):
			return closest
		if not closest.is_empty():
			base = closest.order
			solutions.append(base)
	for i in options.attempts:
		if cancelled():
			return {}
		if solutions.size() >= options.minimum:
			break
		progress.emit("Deneme %d / %d" % [i + 1, options.attempts], 0, 0)
		overall.emit(SOLVE_SHARE + ORDER_SHARE * maxf(float(i) / options.attempts, float(solutions.size()) / options.minimum), solutions.size(), options.minimum)
		if rebuild and (base.is_empty() or (goal.is_empty() and i % 8 == 0 and solutions.size() <= 1)):
			var layout := _lay_out(doc, options, pinned)
			if layout.has("generation_error"):
				return layout
			base = layout.order
			solutions = []
			if not Difficulty.survives_arrivals(doc, base, ARRIVALS, self):
				base = []
			if not base.is_empty():
				solutions.append(base)
		else:
			var candidate := base.duplicate()
			if candidate.is_empty():
				for col in doc.columns.size():
					for box in doc.columns[col]:
						candidate.append(col)
				for j in range(candidate.size() - 1, 0, -1):
					var other := rng.randi_range(0, j)
					var saved: int = candidate[j]
					candidate[j] = candidate[other]
					candidate[other] = saved
				candidate = _pair_order(doc.columns, candidate)
			elif candidate.size() > 1:
				var a := rng.randi_range(0, candidate.size() - 2)
				var b := rng.randi_range(a + 1, mini(candidate.size() - 1, a + 4))
				var tmp: int = candidate[a]
				candidate[a] = candidate[b]
				candidate[b] = tmp
			if not solutions.has(candidate) and wins(doc, candidate, self):
				solutions.append(candidate)
				base = candidate
	if solutions.size() < options.minimum:
		if solutions.is_empty() and searched > 0:
			return {"search_limited": true, "generation_error": "Arama sınırında (%d durum) çözüm bulunamadı. Bu, çözümün olmadığını kanıtlamaz. Deneme sayısını artırın." % searched}
		return {}
	doc.solutions = solutions
	quiet = true
	progress.emit("Zorluk ölçülüyor", 0, 0)
	overall.emit(SOLVE_SHARE + ORDER_SHARE, solutions.size(), options.minimum)
	doc.measured = _measure(doc)
	if cancelled():
		return {}
	doc.settings = options.duplicate(true)
	doc.settings.erase("goal")
	doc.settings.erase("keep_layout")
	doc.settings.erase("special_types")
	doc.settings.erase("special_blocks")
	doc.settings.erase("manual_placements")
	return doc
