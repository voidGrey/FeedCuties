extends GutTest

## Zorluk hazır ayarının özel türleri doldurması, kullanıcı ayarlarını koruması ve üretimdeki sonucu.
const Presets := preload("res://tools/map_generator/special_presets.gd")
const Generator := preload("res://tools/map_generator/generator.gd")
const EditorScene := preload("res://tools/map_generator/map_generator.tscn")
const WORK := "user://test-special-presets.fcmap"


func after_each() -> void:
	if FileAccess.file_exists(WORK):
		DirAccess.remove_absolute(WORK)


static func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	return rng


static func _grid() -> Array:
	return range(24).map(func(y): return range(24).map(func(x): return (int(x / 4) + int(y / 6)) % 6))


func _editor() -> Control:
	var host := Window.new()
	add_child_autofree(host)
	var editor := EditorScene.instantiate()
	host.add_child(editor)
	editor.title.text = "Özel"
	editor._finish({"version": 1, "name": "Özel", "palette": ["ff0000", "00ff00", "0000ff", "ffff00", "00ffff", "ff00ff"],
		"cells": _grid(), "slots": 4, "visible": 3, "columns": [], "solutions": []})
	editor.image_settings = editor.image_settings_panel.options()
	editor.fields.layouts.value = 3
	editor.fields.seed.value = 7
	return editor


func _generate(editor: Control) -> void:
	editor._generate(true)
	while editor.busy:
		await get_tree().process_frame


func test_fill_respects_what_the_user_set_and_clears_only_itself() -> void:
	var blocks := {"hidden_box": {"percent": 40, "limit": 5}, "lock_box": {"percent": 0, "limit": 1}}
	var used := Presets.fill(blocks, "Hard", ["hidden_box", "linked_box", "lock_box", "board"], ["linked_box"], 40, _rng())
	assert_eq(used, ["hidden_box", "linked_box", "lock_box", "board"])
	assert_eq(blocks.hidden_box, {"percent": 40, "limit": 5})
	assert_false(blocks.has("linked_box"))
	assert_gt(blocks.lock_box.percent, 0)
	assert_eq(blocks.lock_box.limit, 1)
	assert_eq(Presets.scaled(blocks, 2.0).lock_box.limit, 1)
	assert_eq(blocks.board.max_hp, 3)
	Presets.clear(blocks)
	assert_eq(blocks.hidden_box, {"percent": 40, "limit": 5})
	assert_eq(blocks.lock_box, {"percent": 0, "limit": 1})
	assert_eq(blocks.board.percent, 0)


func test_automatic_choice_follows_the_difficulty_and_counts_own_kinds() -> void:
	for caption in Presets.AUTO:
		assert_eq(Presets.fill({}, caption, [], [], 40, _rng()).size(), Presets.AUTO[caption][0], caption)
	var used := Presets.fill({}, "Normal", [], ["machine"], 40, _rng())
	assert_eq(used.size(), 2)
	assert_has(used, "machine")


func test_chosen_kinds_are_generated_and_the_level_is_solved() -> void:
	var editor := _editor()
	editor.box_settings.write_special({"on": true, "manual": true, "kinds": ["hidden_box", "lock_box", "board"]})
	await _generate(editor)
	var doc: Dictionary = editor.board.doc
	assert_false(doc.solutions.is_empty(), editor.status.text)
	var counts := Presets.counts(doc)
	for kind in ["hidden_box", "lock_box", "board"]:
		assert_gt(counts.get(kind, 0), 0, kind)
	for kind in ["linked_box", "hidden_stack", "machine"]:
		assert_eq(counts.get(kind, 0), 0, kind)
	assert_true(Generator.wins(doc, doc.solutions[0]))
	assert_string_contains(editor.status.text, "Özel: ")
	# Seçenek kapanınca hazır ayarın doldurdukları sonraki üretimde kalkar.
	editor.box_settings.special.button_pressed = false
	await _generate(editor)
	assert_false(Presets.is_auto(editor.board.doc.special_blocks))
	assert_eq(Presets.counts(editor.board.doc).get("hidden_box", 0), 0)


func test_manual_choice_needs_a_kind_and_the_choice_is_saved() -> void:
	var editor := _editor()
	editor.box_settings.write_special({"on": true, "manual": true, "kinds": []})
	editor._generate(true)
	assert_false(editor.busy)
	assert_string_contains(editor.status.text, "en az bir tür")
	var choice := {"on": true, "manual": true, "kinds": ["linked_box"]}
	editor.box_settings.write_special(choice)
	editor.board.doc.special_blocks = {"linked_box": {"percent": 8, "limit": 3, "auto": 999}}
	editor._write_work(WORK)
	editor.box_settings.write_special(null)
	assert_true(editor._read_work(WORK))
	assert_eq(editor.box_settings.special_choice(), choice)
	assert_true(Presets.is_auto(editor.board.doc.special_blocks))
	# Elle değiştirilen ayar kullanıcıya geçer.
	editor.special_boxes.doc = editor.board.doc
	editor.special_boxes._store(12, "linked_box", "percent")
	assert_false(Presets.is_auto(editor.board.doc.special_blocks))
