extends RefCounted

## Bölümün XP'sini kutu sayısından ve atölyenin ölçtüğü zorluktan hesaplar.
const MOST_BOXES := 60
## Ölçümü olmayan eski bölümlerde zorluk adına göre varsayılan kazanma yüzdeleri: rastgele, dikkatli.
const TYPICAL := [[28, 100], [11, 95], [3, 78], [1, 50]]


static func of(doc: Dictionary) -> int:
	var typical: Array = TYPICAL[clampi(int(doc.get("difficulty", 0)), 0, TYPICAL.size() - 1)]
	var measured: Variant = doc.get("measured")
	var boxes := 0
	for column in doc.columns:
		boxes += column.size()
	return mini(boxes, MOST_BOXES) + roundi((100 - _percent(measured, "random", typical[0])) / 2.0) \
		+ 2 * (100 - _percent(measured, "careful", typical[1]))


static func _percent(measured: Variant, key: String, fallback: int) -> int:
	var value: Variant = measured.get(key) if measured is Dictionary else null
	return clampi(int(value), 0, 100) if value is float or value is int else fallback
