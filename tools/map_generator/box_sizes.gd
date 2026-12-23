extends RefCounted

## Kaynakları kutu boylarına böler ve kurulan sıraya girecek kutuyu seçer.
const MachineRules := preload("res://src/core/machine_rules.gd")


## Renk başına kutu boyları. Yalnızca toplamı `low` değerinin altında kalan renkler ile
## aralığa bölünemeyen toplamlar daha küçük kutu alır.
static func piles(doc: Dictionary, low: int, high: int, rng: RandomNumberGenerator) -> Dictionary:
	var totals := MachineRules.extra_units(doc.get("machines", []))
	for row in doc.cells:
		for color in row:
			if color >= 0:
				totals[color] = totals.get(color, 0) + 1
	var result := {}
	for color in totals:
		result[str(color)] = split(totals[color], low, high, rng)
	return result


static func split(total: int, low: int, high: int, rng: RandomNumberGenerator) -> Array:
	var fewest := ceili(float(total) / high)
	# Ortalama boy aralığın ortasında kalır. Alt sınıra yığılan kutular sütunları uzatır.
	var middle := (low + high) / 2.0
	var size := rng.randf_range((low + middle) / 2.0, (high + middle) / 2.0)
	var count := clampi(roundi(total / size), fewest, maxi(fewest, floori(float(total) / low)))
	var sizes := []
	for i in count:
		sizes.append(floori(float(total) / count) + int(i < total % count))
	# Eşit payları aralığın içinde kalarak ikişer ikişer kaydır.
	for i in range(0, count - 1, 2):
		var room := mini(sizes[i] - low, high - sizes[i + 1])
		if room > 0:
			var moved := rng.randi_range(0, room)
			sizes[i] -= moved
			sizes[i + 1] += moved
	return sizes


## Sıradaki kutuyu yığınından alır. Tamamı toplanabilen kutular önceliklidir. `open`, renk
## başına ulaşılabilen kaynak sayısıdır. Ulaşılabilen renk kalmadıysa boş sözlük döner.
static func next(from: Dictionary, open: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var ready := []
	var partial := []
	for color in open:
		for size in from.get(color, []):
			var item := {"color": color, "size": size}
			if size <= open[color]:
				ready.append(item)
			else:
				partial.append(item)
	if ready.is_empty() and partial.is_empty():
		return {}
	var pick: Dictionary
	if ready.is_empty():
		# En az kaynağı eksik olan kutu slotu en kısa süre tutar.
		partial.sort_custom(func(a, b): return a.size - open[a.color] < b.size - open[b.color])
		pick = partial[0]
	else:
		pick = ready[rng.randi_range(0, ready.size() - 1)]
	from[pick.color].erase(pick.size)
	return pick
