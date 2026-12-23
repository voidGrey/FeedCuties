extends RefCounted

## Uzun bir işin kalan payını ve süresini tahmin eder. Süre, o ana kadarki hızdan çıkarılır.
var fraction := 0.0
var _left := -1.0
var _updated := 0.0


func known() -> bool:
	return fraction > 0.0


## Pay geri gitmez. Erken bulunan çözüm işi ileri sıçratır.
func advance(value: float, elapsed: float) -> void:
	fraction = clampf(maxf(fraction, value), 0.0, 1.0)
	if fraction < 0.02 or elapsed < 1.0:
		return
	var next := elapsed * (1.0 - fraction) / fraction
	# Ani değişimleri yumuşat, saniyeler geri sayar gibi aksın.
	_left = next if _left < 0.0 else lerpf(left(elapsed), next, 0.3)
	_updated = elapsed


func percent_left() -> int:
	return ceili(100.0 * (1.0 - fraction))


## Kalan saniye. Henüz tahmin yoksa -1.
func left(elapsed: float) -> float:
	return -1.0 if _left < 0.0 else maxf(_left - (elapsed - _updated), 0.0)


func clock(elapsed: float) -> String:
	var remaining := left(elapsed)
	var caption := "Geçen %s" % _short(elapsed)
	return caption if remaining < 0.0 else caption + "  ·  kalan en çok ~%s" % _short(ceilf(remaining))


static func _short(seconds: float) -> String:
	var whole := int(seconds)
	return "%d sn" % whole if whole < 60 else "%d dk %d sn" % [whole / 60, whole % 60]
