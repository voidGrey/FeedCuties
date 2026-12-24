extends RefCounted

## Çözüm sırasını bozmadan kutuları sütunlara dağıtır. Tuzak, o hamlede öne gelmiş ama
## hedefleri henüz açılmamış kutudur. Yanlış seçilirse slotu tutar.
const TRIES := 1200
## En uzun ve en kısa sütun arasındaki kutu farkı, ortalama sütunun bu payını geçemez.
const UNEVEN := 0.25


## Her adım {color, size, open} taşır. `open`, hamleden önce renk başına açık kaynak sayısıdır.
## Tuzak oranı `percent` değerine en yakın dengeli dağılımın sütun numaralarını döndürür.
## Başlangıç sırası daha dengesizse (yığma ayarı) o fark korunur, artmaz.
static func arrange(steps: Array, order: Array, columns: int, percent: int, rng: RandomNumberGenerator) -> Array:
	var best := order.duplicate()
	var goal := percent / 100.0
	var error := absf(ratio(steps, best, columns) - goal)
	var allowed := maxi(gap(best, columns), maxi(1, roundi(UNEVEN * steps.size() / columns)))
	for i in TRIES:
		if error < 0.01:
			break
		var trial := best.duplicate()
		# Tek kutu veya kısa bir dizi başka sütuna geçer.
		var start := rng.randi_range(0, trial.size() - 1)
		var column := rng.randi_range(0, columns - 1)
		for j in range(start, mini(trial.size(), start + rng.randi_range(1, 4))):
			trial[j] = column
		if rng.randf() < 0.5:
			# Yer değiştirme sütun boylarını korur.
			trial = best.duplicate()
			var other := rng.randi_range(0, trial.size() - 1)
			trial[start] = best[other]
			trial[other] = best[start]
		if gap(trial, columns) > allowed:
			continue
		var next := absf(ratio(steps, trial, columns) - goal)
		if next <= error:
			best = trial
			error = next
	return best


## En uzun ve en kısa sütun arasındaki kutu farkı.
static func gap(order: Array, columns: int) -> int:
	var sizes := range(columns).map(func(column): return order.count(column))
	return sizes.max() - sizes.min()


## Seçilmeyen ön kutuların tuzak olan payı. Biten sütun tuzak sayılmaz.
static func ratio(steps: Array, order: Array, columns: int) -> float:
	if columns < 2 or steps.is_empty():
		return 0.0
	var front := []
	front.resize(columns)
	front.fill(-1)
	var traps := 0
	for i in range(steps.size() - 1, -1, -1):
		var open: Dictionary = steps[i].open
		for column in columns:
			var j: int = front[column]
			if column != order[i] and j >= 0 and open.get(steps[j].color, 0) < steps[j].size:
				traps += 1
		front[order[i]] = i
	return float(traps) / (steps.size() * (columns - 1))
