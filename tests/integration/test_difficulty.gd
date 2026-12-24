extends GutTest

## Kutu boyları, tuzaklı dizilim, yapay oyuncularla ölçüm ve kalan süre tahmini.
const Codec := preload("res://src/core/level_json.gd")
const Generator := preload("res://tools/map_generator/generator.gd")
const Difficulty := preload("res://tools/map_generator/difficulty.gd")
const BoxSizes := preload("res://tools/map_generator/box_sizes.gd")
const TrapLayout := preload("res://tools/map_generator/trap_layout.gd")
const Estimate := preload("res://tools/map_generator/job_estimate.gd")
const DifficultyPanel := preload("res://tools/map_generator/difficulty_panel.gd")
const BoxSettings := preload("res://tools/map_generator/box_settings.gd")


## Dıştan içe halkalar. Her halka ayrı renktir ve öncekini kaldırmadan açılmaz.
static func _rings() -> Dictionary:
	var cells := []
	for y in 24:
		var row := []
		for x in 24:
			row.append(mini(mini(x, y), mini(23 - x, 23 - y)) / 2)
		cells.append(row)
	return {"version": 1, "name": "Halkalar", "palette": ["ff515e", "3199ff", "ffd23f", "59c36a", "aa66cc", "ffffff"],
		"cells": cells, "slots": 3, "visible": 3, "parallel": 3}


static func _options(change := {}) -> Dictionary:
	var options := {"columns": 4, "units": 50, "min_units": 15, "minimum": 1, "attempts": 24, "seed": 4, "cover": 0, "traps": 80}
	options.merge(change, true)
	return options


static func _boxes(doc: Dictionary) -> Array:
	var result := []
	for column in doc.columns:
		result.append_array(column)
	return result


func test_every_color_is_split_inside_the_unit_range() -> void:
	var rng := RandomNumberGenerator.new()
	for total in range(1, 400):
		rng.seed = total
		var sizes := BoxSizes.split(total, 15, 50, rng)
		assert_eq(sizes.reduce(func(sum, size): return sum + size, 0), total)
		if total < 15:
			assert_eq(sizes, [total])
		elif sizes.min() < 15 or sizes.max() > 50:
			fail_test("%d birim %s olarak bölündü" % [total, sizes])


func test_generated_boxes_keep_the_range_and_the_level_is_solved() -> void:
	var doc := Generator.new().generate(_rings(), _options(), true)
	var sizes := _boxes(doc).map(func(box): return box.remaining)
	assert_between(sizes.min(), 15, 50)
	assert_between(sizes.max(), 15, 50)
	assert_true(Generator.wins(doc, doc.solutions[0]))
	assert_false(Codec.decode(JSON.parse_string(JSON.stringify(doc))).is_empty())


func test_trap_share_moves_toward_the_request_without_changing_the_sequence() -> void:
	var steps := []
	for i in 24:
		# Her kutunun rengi yalnızca kendi hamlesinde ve sonrasında açıktır.
		var open := {}
		for color in i + 1:
			open[str(color)] = 20
		steps.append({"color": str(i), "size": 20, "open": open})
	var order := range(24).map(func(i): return i % 3)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var few := TrapLayout.arrange(steps, order, 3, 50, rng)
	var many := TrapLayout.arrange(steps, order, 3, 90, rng)
	var low := TrapLayout.ratio(steps, few, 3)
	var high := TrapLayout.ratio(steps, many, 3)
	for layout in [few, many]:
		assert_lte(TrapLayout.gap(layout, 3), 2, "Sütun boyları birbirine yakın kalır")
	assert_almost_eq(low, 0.5, 0.05)
	assert_gt(high, 0.8)


func test_measurement_repeats_and_tells_random_from_careful_play() -> void:
	var doc := Generator.new().generate(_rings(), _options({"traps": 100}), true)
	var first := Difficulty.measure(doc, 20)
	assert_eq(Difficulty.measure(doc, 20), first)
	assert_gt(first.careful, first.random)
	assert_between(first.stuck_at, 0, 99)
	var trivial := {"version": 1, "name": "Tek", "palette": ["ff0000"], "cells": [[0, 0]], "slots": 1, "visible": 1, "parallel": 3,
		"columns": [[{"color": 0, "remaining": 2}]]}
	var easy := Difficulty.measure(trivial, 4)
	assert_eq([easy.random, easy.careful], [100, 100])
	assert_true(Difficulty.too_easy(easy))


## Halkaların renkleri çeyreklere göre kayar, böylece birçok farklı sıra kurulabilir.
static func _quarters() -> Dictionary:
	var doc := _rings()
	for y in 24:
		for x in 24:
			doc.cells[y][x] = (doc.cells[y][x] + int(x > 11) * 2 + int(y > 11) * 3) % 6
	return doc


func test_goal_picks_the_layout_closest_to_the_requested_win_rate() -> void:
	var results := []
	for goal in [[100, 100, 0, 100], [0, 0, 0, 100]]:
		var doc := Generator.new().generate(_quarters(), _options({"goal": goal, "layouts": 4, "traps": 60}), true)
		assert_true(Generator.wins(doc, doc.solutions[0]))
		assert_false(doc.settings.has("goal"))
		results.append(doc.measured.random)
	assert_gt(results[0], results[1])


func test_goal_distance_and_rating() -> void:
	var goal := [10, 20, 80, 100]
	assert_eq(Difficulty.miss({"random": 15, "careful": 90}, goal), 0)
	assert_eq(Difficulty.miss({"random": 30, "careful": 75}, goal), 15)
	assert_eq(Difficulty.rating({"random": 30, "careful": 100}), "Easy")
	assert_eq(Difficulty.rating({"random": 0, "careful": 20}), "Extreme")


func test_time_estimate_matches_the_game_scene() -> void:
	var scene := preload("res://scenes/main.tscn").instantiate()
	assert_eq(Difficulty.CARRIER_STEP_SECONDS, scene.CARRIER_STEP_SECONDS)
	assert_eq(Difficulty.FLIGHT_SECONDS, scene.FLIGHT_SECONDS)
	var doc := Generator.new().generate(_rings(), _options(), true)
	var order: Array = doc.solutions[0]
	var preview := Codec.to_level(doc)
	assert_true(Generator.wins(doc, order, null, preview))
	scene.setup_preview(preview)
	add_child_autofree(scene)
	scene.set_process(false)
	var elapsed := 0.0
	var waited := 0.0
	var next := 0
	while not scene.has_won() and elapsed < 600.0:
		waited = waited + 0.05 if next < order.size() and scene.can_play_column(order[next]) else 0.0
		if waited >= Difficulty.THINK_SECONDS:
			scene.play_column(order[next])
			next += 1
			waited = 0.0
		scene._advance_carriers(0.05)
		elapsed += 0.05
	assert_true(scene.has_won())
	assert_almost_eq(float(doc.measured.seconds), elapsed, elapsed * 0.1)


func test_overall_progress_never_exceeds_the_job_and_counts_solutions() -> void:
	var generator := Generator.new()
	var reports := []
	generator.overall.connect(func(fraction, found, needed): reports.append([fraction, found, needed]))
	var doc := generator.generate(_rings(), _options({"goal": [0, 100, 0, 100], "layouts": 3, "minimum": 2}), true)
	assert_eq(doc.solutions.size(), 2)
	assert_true(reports.all(func(report): return report[0] >= 0.0 and report[0] <= 1.0 and report[2] == 2))
	assert_eq(reports.back()[1], 2)


func test_remaining_time_follows_the_pace_and_never_goes_back() -> void:
	var estimate := Estimate.new()
	assert_false(estimate.known())
	assert_eq(estimate.left(5.0), -1.0)
	estimate.advance(0.25, 10.0)
	assert_almost_eq(estimate.left(10.0), 30.0, 0.01)
	assert_almost_eq(estimate.left(14.0), 26.0, 0.01)
	assert_eq(estimate.percent_left(), 75)
	estimate.advance(0.1, 15.0)
	assert_eq(estimate.percent_left(), 75)
	assert_string_contains(estimate.clock(15.0), "kalan")


func test_panel_compares_the_measurement_with_the_chosen_goal() -> void:
	var panel := DifficultyPanel.new()
	add_child_autofree(panel)
	var doc := {"columns": [[{}, {}]], "measured": {"random": 90, "careful": 100, "plays": 60, "seconds": 125, "stuck_at": 40}}
	panel.present(doc, "Hard")
	assert_string_contains(panel._verdict.text, "Fazla kolay")
	assert_string_contains(panel._details.text, "2 dk 05 sn")
	doc.measured.random = 3
	panel.present(doc, "Hard")
	assert_string_contains(panel._verdict.text, "tutuyor")
	panel.clear()
	assert_false(panel._details.visible)


func test_presets_share_the_unit_range_and_get_harder() -> void:
	var settings := BoxSettings.new()
	add_child_autofree(settings)
	var last := 101
	for index in settings.preset.item_count:
		settings.apply_preset(index)
		assert_eq([settings.fields.min_units.value, settings.fields.units.value], [15.0, 50.0])
		assert_lt(settings.goal()[1], last)
		last = settings.goal()[1]
	settings.fields.units.value = 80
	settings.fields.min_units.value = 3
	assert_eq([settings.fields.min_units.value, settings.fields.units.value], [15.0, 50.0])
