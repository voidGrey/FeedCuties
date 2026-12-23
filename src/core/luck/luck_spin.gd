extends RefCounted

## Pencerelerde duran resimlerin ne kazandırdığını hesaplar. Rastgelelik ve kayıt burada yoktur.
const Items := preload("res://src/core/luck/luck_items.gd")
## Altın resmin çarpanı. Altın joker resmi üç resim sayılır, tek başına 2 joker verir.
const GOLDEN := 3
const GEAR_HONEY := 6
const FUNNEL_LIMIT := 5
const FUNNEL_HONEY := 4


## `golden` pencere başına altın resim işaretidir. `growth` filizin o ana kadarki büyümesidir.
## `cells` her pencerenin kazandırdığını, `notes` satıra eklenen toplu ödülleri verir.
static func score(shown: Array, golden: Array, parts: Array, growth: int) -> Dictionary:
	var count := shown.size()
	var shiny := golden.duplicate()
	for i in count:
		if shown[i] == "star":
			for side in _neighbours(i, count, parts):
				shiny[side] = true
	var acting := []
	for i in count:
		acting.append(_acting(shown, i, parts))
	var cells := []
	for i in count:
		cells.append(_plain(acting, i, growth))
	for i in count:
		if acting[i] == "flower":
			for side in _neighbours(i, count, parts):
				cells[side].honey *= 2
				cells[side].boosted = true
	for i in count:
		cells[i].merge({"as": acting[i], "golden": shiny[i]})
		if shiny[i]:
			cells[i].honey *= GOLDEN
			cells[i].gold *= GOLDEN
		if i == 1 and "twin" in parts:
			cells[i].honey *= 2
			cells[i].gold *= 2
	var result := {"cells": cells, "honey": 0, "gold": 0, "jokers": [], "notes": [], "combo": Items.combo_of(acting),
		"seeds": acting.count("seed"), "windmill": "windmill" in acting}
	for cell in cells:
		result.honey += cell.honey
		result.gold += cell.gold
	for kind in Items.Jokers.KINDS:
		var strength := 0
		for i in count:
			if acting[i] == kind:
				strength += GOLDEN if shiny[i] else 1
		for extra in strength - 1:
			result.jokers.append(kind)
	if "gear" in parts:
		for i in count:
			var next := i + 1
			if next == count:
				if not "ring" in parts:
					break
				next = 0
			if acting[i] == acting[next]:
				_add(result, "Dişli", GEAR_HONEY)
	if not result.combo.is_empty():
		var combo: Dictionary = Items.COMBOS[result.combo]
		result.honey += combo.get("honey", 0)
		result.gold += combo.get("gold", 0)
		if combo.has("joker"):
			result.jokers.append(combo.joker)
	if "funnel" in parts and result.honey < FUNNEL_LIMIT:
		_add(result, "Huni", FUNNEL_HONEY)
	return result


static func _add(result: Dictionary, title: String, honey: int) -> void:
	result.honey += honey
	result.notes.append({"title": title, "honey": honey})


static func _neighbours(i: int, count: int, parts: Array) -> Array:
	var sides := []
	for side in [i - 1, i + 1]:
		if "ring" in parts:
			sides.append(posmod(side, count))
		elif side >= 0 and side < count:
			sides.append(side)
	return sides


## Gökkuşağı solundaki ilk farklı resmin, yoksa sağındakinin yerine geçer.
static func _acting(shown: Array, i: int, _parts: Array) -> String:
	if shown[i] != "rainbow":
		return shown[i]
	for step in [-1, 1]:
		var at: int = i + step
		while at >= 0 and at < shown.size():
			if shown[at] != "rainbow":
				return shown[at]
			at += step
	return "cookie"


static func _plain(acting: Array, i: int, growth: int) -> Dictionary:
	var honey := 0
	match acting[i]:
		"strawberry":
			honey = 2
		"cookie":
			honey = 4
		"flower", "windmill", "star":
			honey = 1
		"mushroom":
			honey = 7 if acting.count("mushroom") > 1 else 2
		"seed":
			honey = 1 + growth
		"honeycomb":
			var kinds := {}
			for id in acting:
				kinds[id] = true
			honey = 2 * kinds.size()
	return {"honey": honey, "gold": 5 if acting[i] == "coin" else 0, "boosted": false}
