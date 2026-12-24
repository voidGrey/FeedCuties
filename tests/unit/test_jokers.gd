extends GutTest

const Session := preload("res://src/core/level_session.gd")
const Result := LevelOutcome.Result


func _box(color: String, remaining: int, extra := {}) -> Dictionary:
	var box := {"color": color, "remaining": remaining}
	box.merge(extra)
	return box


## Harfler renk, nokta boş hücredir. En alta boş çıkış sırası eklenir.
func _grid(rows: Array) -> Array:
	var grid := []
	for line in rows:
		var row := []
		for letter in line:
			row.append(null if letter == "." else {"color": letter})
		grid.append(row)
	var corridor := []
	corridor.resize(grid[0].size())
	grid.append(corridor)
	return grid


func _start(rows: Array, columns: Array, slots := 2, boards := [], machines := []) -> LevelSession:
	var exits := []
	for i in slots:
		exits.append(Vector2i(0, rows.size()))
	var session := Session.new(_grid(rows), Vector2i(0, rows.size()), columns, slots, exits, slots * 3, boards, machines)
	session.per_slot = 3
	return session


## Renk başına kutulardaki birim ile onları bekleyen kaynak farkı. Denge korunursa hepsi sıfırdır.
func _imbalance(session: LevelSession) -> Dictionary:
	var sum := {}
	var add := func(color: String, n: int): sum[color] = sum.get(color, 0) + n
	for row in session.grid:
		for cell in row:
			if cell is Dictionary:
				add.call(cell.color, 1)
	for board in session.boards.values():
		for cell in board.cells.values():
			if cell is Dictionary:
				add.call(cell.color, 1)
	for machine in session.machines.values():
		add.call(machine.color, machine.left)
	for carrier in session.carriers:
		if carrier.has("color") and carrier.has("source"):
			add.call(carrier.color, -1)
	for group in session.boxes.columns + [session.boxes.slots]:
		for item in group:
			if item is Dictionary:
				for box in item.get("contents", [item]):
					if box.has("color"):
						add.call(box.color, -box.remaining)
	for color in sum.keys():
		if sum[color] == 0:
			sum.erase(color)
	return sum


func test_pick_takes_a_box_behind_the_front_and_keeps_the_order() -> void:
	var session := _start(["ab", "bc"], [[_box("a", 1), _box("b", 1), _box("c", 1)], [_box("b", 1)]])
	assert_false(session.pick(0, 0, 3), "Öndeki kutu jokersiz de seçilir")
	assert_false(session.pick(0, 2, 2), "Görünmeyen satır seçilemez")
	assert_true(session.pick(0, 2, 3))
	assert_eq(session.boxes.slots[0].color, "c")
	assert_eq(session.boxes.columns[0].map(func(box): return box.color), ["a", "b"])
	assert_true(session.select_column(1))
	assert_false(session.boxes.can_pick(3), "Boş slot kalmadı")


func test_pick_refuses_hidden_boxes_and_opens_locked_ones() -> void:
	var lock := {"special_type": "lock_box", "key": {"id": 1, "x": 1, "y": 0}}
	var session := _start(["ab", "ba"], [[_box("a", 1), _box("b", 1, {"special_type": "hidden_box"})], [_box("b", 1), _box("a", 1, lock)]])
	assert_false(session.pick(0, 1, 3))
	assert_true(session.pick(1, 1, 3))
	assert_eq(session.boxes.slots[0], {"color": "a", "remaining": 1})
	assert_true(session.locked.is_empty())
	var front := _start(["ab"], [[_box("a", 1, lock)], [_box("b", 1)]])
	assert_false(front.select_column(0))
	assert_true(front.pick(0, 0, 3), "Öndeki kilitli kutu da alınır")


func test_jokers_that_clear_the_key_cell_open_the_lock_without_a_path() -> void:
	# Anahtar üst sırada, yolu alttaki "b" kapatıyor.
	var columns := [[_box("a", 1, {"special_type": "lock_box", "key": {"id": 1, "x": 0, "y": 0}})], [_box("b", 1), _box("a", 1)]]
	for use in [func(s): return s.bomb([Vector2i(0, 0)]), func(s): return s.remove_color("a")]:
		var session := _start(["a", "b", "a"], columns)
		assert_eq(session.locked.size(), 1)
		assert_true(use.call(session))
		assert_true(session.locked.is_empty())
	columns[1] = [_box("b", 1), _box("c", 1)]
	var missed := _start(["a", "b", "c"], columns)
	assert_true(missed.bomb([Vector2i(0, 2)]))
	assert_eq(missed.locked.size(), 1, "Anahtara değmeyen bomba kilidi açmaz")


func test_removing_a_finished_mates_color_frees_the_other_end() -> void:
	# "a" ucu bitti ve bekliyor. Aynı renkli başka bir çift sütunda duruyor.
	var first := {"special_type": "linked_box", "pair_id": "p"}
	var second := {"special_type": "linked_box", "pair_id": "q"}
	var session := _start(["ca", "ca", "bb"], [[_box("b", 2, first), _box("a", 1, second)], [_box("c", 1, first), _box("c", 1, second)], [_box("a", 1)]], 3)
	assert_true(session.select_column(0))
	for i in 2:
		var id: int = session.carriers.filter(func(carrier): return not carrier.has("color"))[0].id
		assert_true(session.depart(id))
		assert_true(session.collect_source(id))
	assert_eq(session.boxes.slots[0].remaining, 0)
	assert_eq(session.boxes.slots[1].remaining, 1)
	session.remove_color("a")
	assert_not_null(session.boxes.slots[0], "Eşi süren uç bekler")
	assert_eq(session.boxes.slots[1].pair_id, "p")
	while not session.carriers.is_empty():
		var id: int = session.carriers[0].id
		session.depart(id)
		session.collect_source(id)
		session.deliver_to_pit(id)
	assert_null(session.boxes.slots[0])
	assert_null(session.boxes.slots[1])


func test_pick_brings_a_linked_mate_from_another_row() -> void:
	var link := {"special_type": "linked_box", "pair_id": "p"}
	var session := _start(["ab", "cd"], [[_box("a", 1, link), _box("c", 1)], [_box("d", 1), _box("b", 1, link)]])
	assert_eq(session.boxes.selection(0), [])
	assert_true(session.pick(0, 0, 3))
	assert_eq(session.boxes.slots.map(func(box): return box.color), ["a", "b"])
	assert_eq(session.boxes.entered_rows, {0: 0, 1: 1})
	var full := _start(["ab", "cd"], [[_box("a", 1, link), _box("c", 1)], [_box("d", 1), _box("b", 1, link)]], 1)
	assert_false(full.pick(0, 0, 3), "Çift iki boş slot ister")


func test_bomb_removes_units_from_carriers_then_slots_then_top_boxes() -> void:
	# Yalnızca alttaki kaynağa yol var. Taşıyıcı ona atanır.
	var session := _start(["a", "a", "a", "a", "a", "a"], [[_box("a", 2), _box("a", 1), _box("a", 3)]], 1)
	assert_true(session.select_column(0))
	assert_eq(session.carriers.size(), 1)
	var id: int = session.carriers[0].id
	assert_true(session.bomb([Vector2i(0, 5)]))
	assert_false(session.carriers.any(func(carrier): return carrier.id == id))
	assert_eq(session.boxes.slots[0].remaining, 1)
	assert_true(session.bomb([Vector2i(0, 0)]))
	assert_eq(session.boxes.slots[0].remaining, 1, "Kalan birim yeni kaynağa ayrılmıştı")
	assert_eq(session.boxes.columns[0].map(func(box): return box.remaining), [3])
	assert_eq(_imbalance(session), {})
	assert_false(session.bomb([Vector2i(0, 0), Vector2i(9, 9)]), "Kaynak yoksa etkisiz")


func test_bomb_area_grows_with_the_picture_and_is_clipped() -> void:
	var small := _start(["aaaaaaaa", "aaaaaaaa", "aaaaaaaa", "aaaaaaaa", "aaaaaaaa"], [[_box("a", 40)]])
	assert_eq(small.blast_cells(Vector2i(4, 2)).size(), 16)
	assert_eq(small.blast_cells(Vector2i(0, 0)).size(), 4)
	var rows := []
	for i in 48:
		rows.append("a".repeat(48))
	assert_eq(_start(rows, [[_box("a", 48 * 48)]]).blast_cells(Vector2i(24, 24)).size(), 64)


func test_removing_the_last_sources_wins_at_once() -> void:
	var session := _start(["a", "b"], [[_box("a", 1)], [_box("b", 1)]], 1)
	assert_true(session.select_column(0))
	assert_eq(session.outcome, Result.LOSS)
	assert_true(session.remove_color("b"))
	assert_eq(session.outcome, Result.CONTINUE)
	assert_true(session.bomb([Vector2i(0, 0)]))
	assert_eq(session.outcome, Result.WIN)


func test_color_removal_clears_boards_stacks_machines_and_unlinks_mates() -> void:
	var link := {"special_type": "linked_box", "pair_id": "p"}
	var session := _start(["ab.b", "bacc"], [
		[_box("a", 1, link), _box("c", 1), _box("b", 2, {"special_type": "hidden_stack", "stack_size": 2, "show_count": true}), _box("a", 1)],
		[_box("b", 3, link), {"special_type": "hammer", "target": 1}, _box("c", 1)],
	], 2, [{"id": 1, "hp": 1, "cells": [[0, 1]]}],
		[{"id": 1, "x": 2, "y": 0, "color": "b", "capacity": 2, "area": [[1, 0]]}])
	assert_eq(_imbalance(session), {})
	assert_true(session.select_column(0))
	assert_true(session.remove_color("b"))
	assert_true(session.machines.is_empty())
	assert_null(session.grid[0][2])
	assert_true(session.boards.is_empty())
	assert_null(session.grid[1][0])
	assert_eq(session.boxes.slots[1], null)
	assert_false(session.boxes.slots[0].has("pair_id"))
	assert_eq(session.boxes.columns.map(func(queue): return queue.size()), [2, 1])
	assert_eq(session.remaining(), 4)
	assert_eq(_imbalance(session), {})
	assert_false(session.remove_color("b"))


func test_jokers_at_random_moments_keep_every_color_balanced() -> void:
	var rng := RandomNumberGenerator.new()
	var used := {"pick": 0, "bomb": 0, "color": 0}
	var wins := 0
	for round_seed in 250:
		rng.seed = round_seed + 1
		var link := {"special_type": "linked_box", "pair_id": "p"}
		var rows := ["aabbccdd", "abcdabcd", "ddccbbaa", "bbbb.ccc", "aaaadddd", "cbcbcbcb"]
		var session := _start(rows, [
			[_box("a", 4), _box("b", 5, link), _box("c", 3), _box("d", 3)],
			[_box("d", 6), _box("a", 3, link), _box("b", 4, {"special_type": "hidden_stack", "stack_size": 2, "show_count": false}), _box("c", 6)],
			[_box("b", 4, {"special_type": "linked_box", "pair_id": "q"}), {"special_type": "hammer", "target": 1}, _box("a", 3, {"special_type": "lock_box", "key": {"id": 1, "x": 4, "y": 3}}), _box("c", 6)],
			[_box("d", 1, {"special_type": "linked_box", "pair_id": "q"}), _box("c", 1, {"special_type": "hidden_box"}), _box("b", 2)],
		], 4, [{"id": 1, "hp": 1, "cells": [[0, 0], [1, 0], [2, 1]]}],
			[{"id": 1, "x": 4, "y": 3, "color": "b", "capacity": 3, "area": [[0, 3], [1, 3], [2, 3], [3, 3]]}] if round_seed % 2 else [])
		# Sayılar elle dengelenmez. Fark, rengin en büyük kutusunda kapatılır.
		var gap := _imbalance(session)
		for color in gap:
			var largest := {"remaining": 0}
			for queue in session.boxes.columns:
				for box in queue:
					if box.get("color") == color and box.remaining > largest.remaining:
						largest = box
			largest.remaining += gap[color]
			assert_gt(largest.remaining, 0)
		for step in 400:
			if session.outcome == Result.WIN:
				wins += 1
				break
			var roll := rng.randf()
			if roll < 0.02 and session.pick(rng.randi_range(0, 3), rng.randi_range(0, 2), 3):
				used.pick += 1
			elif roll < 0.05 and session.bomb(session.blast_cells(Vector2i(rng.randi_range(0, 8), rng.randi_range(0, 6)))):
				used.bomb += 1
			elif roll < 0.055 and session.remove_color("abcd"[rng.randi_range(0, 3)]):
				used.color += 1
			elif roll < 0.3 or session.carriers.is_empty():
				session.select_column(rng.randi_range(0, 3))
			else:
				var carrier: Dictionary = session.carriers[rng.randi_range(0, session.carriers.size() - 1)]
				if not carrier.has("color"):
					session.depart(carrier.id)
				elif not carrier.get("loaded", false):
					session.collect_source(carrier.id)
				else:
					session.deliver_to_pit(carrier.id)
			if not _imbalance(session).is_empty() or session.remaining() < 0:
				fail_test("Tohum %d, adım %d: %s" % [round_seed, step, _imbalance(session)])
				return
			for slot in session.boxes.slots.size():
				var held: Variant = session.boxes.slots[slot]
				if held != null and held.remaining == 0 and not session.boxes.slots.any(func(mate):
						return mate != null and mate.remaining > 0 and mate.get("pair_id", "") == held.get("pair_id")):
					fail_test("Tohum %d: biten kutu slot %d içinde kaldı" % [round_seed, slot])
					return
				if held != null and not session.slot_order.has(slot):
					fail_test("Tohum %d: slot %d sırada yok" % [round_seed, slot])
					return
	for kind in used:
		assert_gt(used[kind], 25, kind)
	assert_gt(wins, 20)
