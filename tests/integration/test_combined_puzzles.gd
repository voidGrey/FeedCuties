extends GutTest

## Altı özel mekaniği birlikte sınar: gizli kutu, bağlı çift, yığın, kilit, tahta ve generatör.
const Codec := preload("res://src/core/level_json.gd")
const Generator := preload("res://tools/map_generator/generator.gd")
const MainScene := preload("res://scenes/main.tscn")
const Win := LevelOutcome.Result.WIN
const Loss := LevelOutcome.Result.LOSS


static func _box(color: int, remaining: int, extra := {}) -> Dictionary:
	var box := {"color": color, "remaining": remaining}
	box.merge(extra)
	return box


## Çekiçler tahtayı kaldırır, altındaki anahtar kilidi açar. Yığın bitince bağlı çift öne gelir.
static func _combined() -> Dictionary:
	return {"version": 1, "name": "Altı mekanik", "palette": ["ff515e", "3199ff", "ffd23f", "59c36a"], "slots": 2, "visible": 3, "parallel": 3,
		"cells": [[1, 1, -1, 0, 0], [1, 1, 2, 2, 0], [0, 2, 2, 3, 3], [0, 0, 3, 3, 3]],
		"columns": [
			[_box(3, 3), _box(2, 2, {"special_type": "hidden_box"}), _box(1, 2)],
			[_box(3, 2), _box(2, 2, {"special_type": "hidden_stack", "stack_size": 2, "show_count": true}), _box(1, 2), _box(0, 3, {"special_type": "linked_box", "pair_id": "a"})],
			[_box(0, 2), _box(2, 2, {"special_type": "lock_box", "key": {"id": 1, "x": 1, "y": 2}}), _box(0, 1, {"special_type": "linked_box", "pair_id": "a"})]],
		"boards": [{"id": 1, "hp": 2, "cells": [[0, 2], [1, 2]]}],
		"hammers": [{"column": 0, "row": 1, "target": 1}, {"column": 1, "row": 1, "target": 1}],
		"machines": [{"id": 1, "x": 2, "y": 0, "color": 2, "capacity": 2, "area": [[1, 2], [2, 2]]}]}


static func _decoded(change := {}) -> Dictionary:
	var doc := _combined()
	doc.merge(change, true)
	return Codec.decode(JSON.parse_string(JSON.stringify(doc)))


## Kayıtta kilidin içindeki kutudan önce toplanamayan bir hücreye taşınan anahtar.
static func _locked_out() -> Dictionary:
	var doc := _combined()
	doc.slots = 3
	doc.columns[2][1].key = {"id": 1, "x": 0, "y": 2}
	return Codec.decode(doc)


static func _automatic(seed_value: int) -> Dictionary:
	var cells := []
	for y in 10:
		var row := []
		for x in 10:
			row.append(-1 if absi(x * 2 - 9) + absi(y * 2 - 9) > 13 else (x + y) / 5)
		cells.append(row)
	var doc := {"version": 1, "name": "Otomatik", "palette": ["ff515e", "3199ff", "ffd23f", "59c36a"], "cells": cells, "slots": 4, "visible": 3, "parallel": 3}
	return Generator.new().generate(doc, _options(seed_value), true)


static func _options(seed_value: int) -> Dictionary:
	return {"columns": 4, "units": 6, "min_units": 2, "minimum": 1, "attempts": 40, "seed": seed_value, "cover": 20, "shuffle": 30, "lookahead": 4,
		"special_types": ["hidden_box", "linked_box", "hidden_stack", "lock_box", "board", "machine"],
		"special_blocks": {"hidden_box": {"percent": 30, "limit": 2}, "linked_box": {"percent": 30, "limit": 1, "max_gap": 1},
			"hidden_stack": {"percent": 30, "limit": 1, "min_size": 2, "max_size": 3, "show_count": true}, "lock_box": {"percent": 40, "limit": 1},
			"board": {"percent": 60, "limit": 1, "min_hp": 1, "max_hp": 2, "size": 4}, "machine": {"percent": 100, "limit": 1, "min_capacity": 3, "max_capacity": 5, "reach": 2}}}


## Arıların çıkış, toplama ve varış sırasını karıştırır. Paralel oynatmada boş slot beklemeden dolar.
static func _shuffled(level: Dictionary, order: Array, rng: RandomNumberGenerator, parallel: bool) -> LevelSession:
	var session := LevelData.create_session(level)
	var next := 0
	while session.outcome == LevelOutcome.Result.CONTINUE:
		var idle := session.carriers.is_empty()
		if next < order.size() and (idle or parallel and rng.randf() < 0.5) and session.select_column(order[next]):
			next += 1
			continue
		if idle:
			break
		var carrier: Dictionary = session.carriers[rng.randi_range(0, session.carriers.size() - 1)]
		if not carrier.has("color"):
			session.depart(carrier.id)
		elif not carrier.get("loaded", false):
			session.collect_source(carrier.id)
		else:
			session.deliver_to_pit(carrier.id)
	return session


func test_parallel_arrivals_match_serial_and_honor_cancellation() -> void:
	var doc := _decoded()
	var order: Array = Generator.solve(doc, 1000).order
	var level := Codec.to_level(doc)
	var serial := Generator.Difficulty._check_arrivals(level, order, 0, 17, 1, null)
	assert_true(serial)
	assert_eq(Generator.Difficulty.survives_arrivals(doc, order, 17), serial)
	assert_false(Generator.Difficulty.survives_arrivals(doc, [], 17))
	var job := Generator.new()
	job.cancel()
	assert_false(Generator.Difficulty.survives_arrivals(doc, order, 17, job))


func test_combined_level_uses_every_mechanic_and_is_solved_repeatably() -> void:
	var doc := _decoded()
	assert_false(doc.is_empty())
	var found := Generator.solve(doc, 1000)
	assert_false(found.order.is_empty())
	assert_false(found.proven)
	assert_eq(Generator.solve(doc, 1000), found)
	assert_true(Generator.wins(doc, found.order))
	var session := LevelData.create_session(Codec.to_level(doc))
	assert_false(session.boxes.columns.any(func(column): return column.is_empty()))
	for column in found.order:
		assert_true(session.select_column(column))
		assert_true(Generator._settle(session, null))
	assert_eq(session.outcome, Win)
	assert_eq(session.strikes.size(), 2)
	assert_eq(session.unlocked.size(), 1)
	assert_eq(session.refills.size(), 2)
	assert_false(session.has_waiting_boxes())


func test_every_mechanic_is_generated_together_and_repeats_with_the_seed() -> void:
	for seed_value in [1, 2, 3]:
		var doc := _automatic(seed_value)
		var kinds := {}
		for column in doc.columns:
			for box in column:
				kinds[box.get("special_type", "")] = true
		assert_true(kinds.has_all(["hidden_box", "linked_box", "hidden_stack", "lock_box"]))
		assert_eq([doc.boards.size(), doc.machines.size()], [1, 1])
		assert_eq(doc.hammers.size(), doc.boards[0].hp)
		assert_true(Generator.wins(doc, doc.solutions[0]))
		var again := _automatic(seed_value)
		for key in ["columns", "boards", "hammers", "machines", "solutions"]:
			assert_eq(again[key], doc[key])


func test_replay_wins_with_any_arrival_order() -> void:
	var docs := [_decoded(), _automatic(1), _automatic(2), _automatic(3)]
	docs[0].solutions = [Generator.solve(docs[0], 1000).order]
	var rng := RandomNumberGenerator.new()
	for index in docs.size():
		var preview := Codec.to_level(docs[index])
		var order: Array = docs[index].solutions[0]
		assert_true(Generator.wins(docs[index], order, null, preview))
		for parallel in [false, true]:
			var lost := []
			for seed_value in (150 if index == 0 else 25):
				rng.seed = seed_value
				if _shuffled(preview, order, rng, parallel).outcome != Win:
					lost.append(seed_value)
			assert_eq(lost, [], "bölüm %d, paralel %s" % [index, parallel])
		var free_lost := 0
		for seed_value in 100:
			rng.seed = seed_value
			if _shuffled(Codec.to_level(docs[index]), order, rng, false).outcome != Win:
				free_lost += 1
		assert_eq(free_lost, 0, "bölüm %d, normal oyun" % index)


func test_unsolvable_level_differs_from_reaching_the_search_limit() -> void:
	var options := {"slots": 2, "columns": 3, "units": 3, "minimum": 1, "attempts": 0, "seed": 1}
	for doc in [_decoded({"slots": 1}), _locked_out()]:
		var found := Generator.solve(doc, 1000)
		assert_eq(found.order, [])
		assert_true(found.proven)
		assert_string_contains(Generator.new().generate(doc, options, false).generation_error, "çözümü yok")
		var cut := Generator.solve(doc, 5)
		assert_eq(cut, {"order": [], "proven": false, "states": 5})
	# Aynı bölüm düşük sınırda "yok" diye bildirilmez, yüksek sınırda çözülür.
	assert_eq(Generator.solve(_decoded(), 2), {"order": [], "proven": false, "states": 2})
	var limited := Generator.new()
	limited.search_states = 2
	var error: String = limited.generate(_decoded(), options, false).generation_error
	assert_string_contains(error, "kanıtlamaz")
	assert_false(error.contains("çözümü yok"))
	assert_false(Generator.new().generate(_decoded(), options, false).solutions.is_empty())


func test_solver_agrees_with_trying_every_order() -> void:
	var rng := RandomNumberGenerator.new()
	var totals := {true: 0, false: 0}
	for seed_value in 80:
		rng.seed = seed_value
		var cells := []
		var counts := [0, 0, 0]
		for y in 3:
			cells.append([])
			for x in 3:
				var color := rng.randi_range(0, 2)
				cells[y].append(color)
				counts[color] += 1
		var columns := [[], []]
		for color in 3:
			while counts[color] > 0:
				var size := rng.randi_range(1, mini(3, counts[color]))
				counts[color] -= size
				var column: Array = columns[rng.randi_range(0, 1)]
				column.insert(rng.randi_range(0, column.size()), _box(color, size))
		if columns.any(func(column): return column.is_empty()):
			continue
		var doc := {"name": "Küçük", "palette": ["ff0000", "00ff00", "0000ff"], "cells": cells, "columns": columns, "slots": 1, "visible": 2,
			"boards": [{"id": 1, "hp": 1, "cells": [[rng.randi_range(0, 2), rng.randi_range(0, 2)]]}],
			"hammers": [{"column": 0, "row": rng.randi_range(0, columns[0].size()), "target": 1}]}
		var found := Generator.solve(doc, 5000)
		var solvable := _any_order_wins(doc, [])
		assert_eq(not found.order.is_empty(), solvable, "tohum %d" % seed_value)
		assert_eq(found.proven, not solvable, "tohum %d" % seed_value)
		totals[solvable] += 1
	assert_gt(totals[true], 5)
	assert_gt(totals[false], 5)


# Kopya veya durum özeti kullanmaz. Her sırayı bölümün başından oynatır.
func _any_order_wins(doc: Dictionary, order: Array) -> bool:
	for column in doc.columns.size():
		var session := LevelData.create_session(Codec.to_level(doc))
		var played := true
		for step in order + [column]:
			played = played and session.select_column(step) and Generator._settle(session, null)
		if played and (session.outcome == Win or session.outcome != Loss and _any_order_wins(doc, order + [column])):
			return true
	return false


func test_refills_keep_full_slots_alive_until_the_win() -> void:
	var doc := {"name": "Dolu", "palette": ["ff0000"], "cells": [[-1], [0]], "slots": 2, "visible": 1,
		"columns": [[_box(0, 3)], [_box(0, 3)]], "machines": [{"id": 1, "x": 0, "y": 0, "color": 0, "capacity": 5, "area": [[0, 1]]}]}
	var session := LevelData.create_session(Codec.to_level(doc))
	assert_true(session.select_column(0) and session.select_column(1))
	assert_false(session.boxes.slots.has(null))
	for left in range(5, 0, -1):
		assert_eq(session.outcome, LevelOutcome.Result.CONTINUE)
		var id: int = session.carriers[0].id
		assert_true(session.depart(id) and session.collect_source(id) and session.deliver_to_pit(id))
	assert_eq(session.outcome, LevelOutcome.Result.CONTINUE)
	assert_true(Generator._settle(session, null))
	assert_eq(session.outcome, Win)


func _game(level: Dictionary, preview: bool, path := "") -> Node:
	var game := MainScene.instantiate()
	if not path.is_empty():
		game.encounter_records_path = path
	if preview:
		game.setup_preview(level)
	else:
		game.starting_level = level
	add_child_autofree(game)
	game.set_process(false)
	return game


func _confirm_all(game: Node) -> Array:
	var shown := []
	var panel := game.get_node("FirstEncounter")
	while panel.visible:
		assert_true(get_tree().paused)
		assert_false(game.can_process())
		shown.append(panel._kind)
		panel.get_node("Panel/VBox/Confirm").pressed.emit()
	assert_false(get_tree().paused)
	return shown


func _play(game: Node, order: Array, delta: float, parallel: bool) -> Array:
	var shown := _confirm_all(game)
	for column in order:
		for step in 4000:
			if not game.is_in_motion() or parallel and game.can_play_column(column):
				break
			game._advance_carriers(delta)
			shown.append_array(_confirm_all(game))
		assert_true(game.play_column(column))
		shown.append_array(_confirm_all(game))
	for step in 4000:
		if not game.is_in_motion():
			break
		game._advance_carriers(delta)
		shown.append_array(_confirm_all(game))
	return shown


func test_same_moves_win_in_the_game_and_in_the_replay() -> void:
	var doc := _decoded()
	var order: Array = Generator.solve(doc, 1000).order
	var preview := Codec.to_level(doc)
	assert_true(Generator.wins(doc, order, null, preview))
	for delta in [0.03, 0.11]:
		for mode in ["oyun", "izle", "paralel"]:
			var path := "user://combined-%d.json" % Time.get_ticks_usec()
			var game := _game(Codec.to_level(doc) if mode == "oyun" else preview, mode != "oyun", path)
			_play(game, order, delta, mode == "paralel")
			assert_true(game.has_won(), "%s %.2f" % [mode, delta])
			await get_tree().create_timer(0.3).timeout
			# Kart, geri gelen resmin kutlaması bitince görünür. Dokunuş kutlamayı geçer.
			assert_false(game.get_node("HUD/Result").visible)
			assert_true(game._victory.playing)
			var tap := InputEventScreenTouch.new()
			tap.pressed = true
			tap.position = Vector2(180, 200)
			game._input(tap)
			assert_true(game.get_node("HUD/Result").visible)
			DirAccess.remove_absolute(path)
			game.queue_free()
			await get_tree().process_frame


func test_tutorials_queue_once_and_hidden_box_opens() -> void:
	var doc := _decoded()
	var path := "user://tutorials-%d.json" % Time.get_ticks_usec()
	var game := _game(Codec.to_level(doc), false, path)
	var shown := _confirm_all(game)
	assert_eq(shown, ["lock_box", "board", "machine", "hidden_box", "hidden_stack", "linked_box"])
	assert_true(game._box_presentation(0, 2).hidden)
	assert_true(game.play_column(0))
	assert_false(game._box_presentation(0, 0).get("hidden", false))
	game.queue_free()
	await get_tree().process_frame
	var again := _game(Codec.to_level(doc), false, path)
	assert_eq(_confirm_all(again), [])
	DirAccess.remove_absolute(path)


func test_real_deadlock_is_shown_after_the_automatic_events() -> void:
	var doc := {"name": "Kilit", "palette": ["ff0000", "0000ff"], "cells": [[1], [0]], "slots": 1, "visible": 2,
		"columns": [[_box(1, 1)], [_box(0, 1)]], "boards": [{"id": 1, "hp": 1, "cells": [[0, 0]]}],
		"hammers": [{"column": 0, "row": 1, "target": 1}]}
	var game := _game(Codec.to_level(doc), true)
	_confirm_all(game)
	assert_true(game.play_column(0))
	assert_eq(game.session.outcome, Loss)
	assert_false(game.get_node("HUD/Result").visible)
	for step in 100:
		if not game.is_in_motion():
			break
		assert_false(game.get_node("HUD/Result").visible)
		game._advance_carriers(0.05)
	assert_true(game.get_node("HUD/Result").visible)
	assert_eq(game._outcome_message(), "Kilitlendin")


func test_manual_edit_survives_save_export_and_replay_and_blocks_unsolvable_drafts() -> void:
	var window := Window.new()
	add_child_autofree(window)
	var editor := preload("res://tools/map_generator/map_generator.tscn").instantiate()
	window.add_child(editor)
	editor.title.text = "Uçtan uca"
	var options := _options(1)
	for key in editor.fields:
		if options.has(key):
			editor.fields[key].value = options[key]
	editor.fields.slots.value = 4
	editor.fields.visible.value = 3
	var start := _automatic(1)
	start.columns = []
	start.solutions = []
	for key in ["boards", "hammers", "machines"]:
		start[key] = []
	start.special_types = options.special_types.duplicate()
	start.special_blocks = options.special_blocks.duplicate(true)
	editor._display(start)
	editor.image_settings = editor.image_settings_panel.options()
	editor._generate(true)
	while editor.busy:
		await get_tree().process_frame
	assert_eq(editor.replay.item_count, 1, editor.status.text)
	assert_eq(editor.board.doc.machines.size(), 1)
	# Elle ikinci bir tahta ekle ve çekicini bağla.
	var used: Array = editor.board.doc.boards[0].cells
	var free: Array = [[4, 0], [5, 0], [4, 1], [5, 1], [3, 1], [6, 1]].filter(func(pair): return pair not in used)
	editor.board.board_id = 9
	editor.board.board_hp = 1
	editor.board._paint_board(Vector2i(free[0][0], free[0][1]), true)
	editor.board.painted.emit()
	assert_true(editor._publication().is_empty())
	editor._generate(false)
	assert_false(editor.busy and editor.replay.item_count > 0)
	while editor.busy:
		await get_tree().process_frame
	assert_string_contains(editor.status.text, "Tahta 9 için 1 çekiç eksik")
	assert_true(editor._publication().is_empty())
	var blocked := "user://blocked-%d.json" % Time.get_ticks_usec()
	editor._save(blocked)
	assert_false(FileAccess.file_exists(blocked))
	editor.board.doc.hammers.append({"column": 0, "row": 1, "target": 9, "fixed": true})
	editor._generate(false)
	while editor.busy:
		await get_tree().process_frame
	var path := "user://combined-%d.fcmap" % Time.get_ticks_usec()
	editor._write_work(path)
	editor._read_work(path)
	DirAccess.remove_absolute(path)
	assert_eq(editor.board.doc.boards.size(), 2)
	# Açılan çalışma, yayından önce yeniden doğrulanır.
	editor._generate(false)
	while editor.busy:
		await get_tree().process_frame
	var exported: Dictionary = editor._publication()
	assert_false(exported.is_empty(), editor.status.text)
	var restored := Codec.decode(JSON.parse_string(JSON.stringify(exported)))
	assert_true(Generator.wins(restored, restored.solutions[0]))
	var game := _game(Codec.to_level(restored), true)
	_play(game, restored.solutions[0], 0.1, false)
	assert_true(game.has_won())
	# Yeniden üretim sabit tahtayı ve çekicini korur.
	editor._generate(true)
	while editor.busy:
		await get_tree().process_frame
	assert_true(editor.board.doc.boards.any(func(item): return item.id == 9 and item.get("fixed", false)), editor.status.text)
	assert_false(editor._publication().is_empty(), editor.status.text)
	await get_tree().process_frame
	await get_tree().process_frame


func test_older_levels_still_win_with_their_saved_moves() -> void:
	for name in ["filiz", "panda", "dinazor", "penguen", "unicorn"]:
		var doc := Codec.decode(JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/levels/%s.json" % name)))
		assert_false(doc.is_empty())
		assert_gt(doc.solutions.size(), 0)
		# Panda 50 sıra taşır. Baştan ve sondan birer sıra gerilemeyi yakalamaya yeter.
		for order in [doc.solutions.front(), doc.solutions.back()]:
			assert_true(Generator.wins(doc, order), name)
