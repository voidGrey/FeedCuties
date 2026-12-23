extends RefCounted

## Çözüm sırasını bozmadan kutuları sütunlara dağıtır. Tuzak, o hamlede öne gelmiş ama
## hedefleri henüz açılmamış kutudur. Yanlış seçilirse slotu tutar.
const TRIES := 1200


## Her adım {color, size, open} taşır. `open`, hamleden önce renk başına açık kaynak sayısıdır.
## Tuzak oranı `percent` değerine en yakın dağılımın sütun numaralarını döndürür.
static func arrange(steps: Array, order: Array, columns: int, percent: int, rng: RandomNumberGenerator) -> Array:
	var best := order.duplicate()
	var goal := percent / 100.0
	var error := absf(ratio(steps, best, columns) - goal)
	for i in TRIES:
		if error < 0.01:
			break
		var trial := best.duplicate()
		# Tek kutu veya kısa bir dizi başka sütuna geçer.
		var start := rng.randi_range(0, trial.size() - 1)
		var column := rng.randi_range(0, columns - 1)
		for j in range(start, mini(trial.size(), start + rng.randi_range(1, 4))):
			trial[j] = column
		var next := absf(ratio(steps, trial, columns) - goal)
		if next <= error:
			best = trial
			error = next
	return best


## Seçilmeyen ön kutuların tuzak olan payı. Biten sütun tuzak sayılmaz, bu da dengeli dağıtır.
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
