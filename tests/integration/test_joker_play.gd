extends GutTest

const MainScene := preload("res://scenes/main.tscn")
const Codec := preload("res://src/core/level_json.gd")
const Campaign := preload("res://src/level_downloads.gd")
const Result := LevelOutcome.Result

var wallet: Node
var game: Control


func before_each() -> void:
	wallet = Campaign.new()
	wallet.directory = "user://joker-test-" + Crypto.new().generate_random_bytes(8).hex_encode()
	add_child_autofree(wallet)


func after_each() -> void:
	var dir := DirAccess.open(wallet.directory)
	if dir:
		for file in dir.get_files():
			dir.remove(file)
		DirAccess.remove_absolute(wallet.directory)


## 8×8 resim. Üst yarı kırmızı, alt yarı mavi. Kırmızıya önce mavi toplanınca ulaşılır.
func start(slots := 2) -> void:
	var cells := []
	for y in 8:
		var row := []
		row.resize(8)
		row.fill(0 if y < 4 else 1)
		cells.append(row)
	var doc := {"version": 1, "name": "Joker", "palette": ["ff0000", "0000ff"], "cells": cells, "slots": slots, "visible": 3,
		"columns": [[{"color": 0, "remaining": 16}, {"color": 1, "remaining": 16}], [{"color": 0, "remaining": 16}, {"color": 1, "remaining": 16}]]}
	game = MainScene.instantiate()
	game.campaign = wallet
	game.starting_level = Codec.to_level(Codec.decode(doc))
	game._encounter_records = {"basics": true}
	game.encounter_records_path = "user://joker-test-none.json"
	add_child_autofree(game)
	game.set_process(false)
	game._coach.stop()


func tap(point: Vector2) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = point
		game.get_node("HUD/JokerAim")._gui_input(event)


func test_pick_flies_the_chosen_box_and_uses_one_from_stock() -> void:
	start()
	game.choose_joker("pick")
	var aim: Control = game.get_node("HUD/JokerAim")
	assert_true(aim.visible)
	assert_false(game.play_column(0), "Hedef seçerken oyun bekler")
	tap(game.display_regions.box_stacks[0][0].get_center())
	assert_true(aim.visible, "Geçersiz hedef joker harcamaz")
	assert_eq(wallet.jokers.pick, 1)
	var front: Vector2 = game.get_node("World/Boxes/Box_0_0").position
	tap(game.display_regions.box_stacks[0][1].get_center())
	assert_false(aim.visible)
	assert_eq(wallet.jokers.pick, 0)
	assert_eq(game.session.boxes.slots[0].color, "1")
	assert_eq(game.get_node("World/Boxes/Box_0_0").position, front, "Öndeki kutu yerinde kalır")
	game._advance_carriers(0.4)
	game._advance_carriers(1.0)
	assert_lt(game.session.remaining(), 64)


func test_bomb_and_color_work_while_bees_are_flying() -> void:
	start()
	game.choose_joker("pick")
	tap(game.display_regions.box_stacks[0][1].get_center())
	game._advance_carriers(0.1)
	game.choose_joker("bomb")
	tap(game._board_cell_rect(4, 6).position)
	assert_eq(wallet.jokers.bomb, 0)
	assert_eq(game.session.remaining(), 48)
	assert_false(game.has_node("World/Sources/Source_4_6"))
	for step in 4:
		game._advance_carriers(0.25)
	var before: int = game.session.remaining()
	game.choose_joker("color")
	tap(game._board_cell_center(Vector2i(3, 0)))
	assert_eq(wallet.jokers.color, 0)
	assert_lt(game.session.remaining(), before)
	assert_eq(game._cells_of("0"), [])
	for id in game._carrier_motion:
		assert_true(game.session.carriers.any(func(carrier): return carrier.id == id))
	for step in 200:
		if game.session.outcome != Result.CONTINUE:
			break
		game.play_column(step % 2)
		game._advance_carriers(0.25)
	assert_eq(game.session.outcome, Result.WIN)


func test_missing_joker_cannot_be_used_or_bought() -> void:
	start()
	wallet.jokers.bomb = 0
	wallet.gold = 1000
	game._refresh_jokers()
	assert_true(game.get_node("HUD/Boosters/Bomb").disabled)
	game.choose_joker("bomb")
	assert_false(game._aim.visible)
	assert_false(game.get_node("HUD/Purchase").visible)
	assert_eq(wallet.gold, 1000)


func test_cancel_keeps_the_joker() -> void:
	start()
	game.choose_joker("bomb")
	assert_true(game._aim.visible)
	game.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	assert_false(game._aim.visible)
	assert_false(game.get_node("HUD/PauseMenu").visible)
	assert_eq(wallet.jokers.bomb, 1)
	assert_eq(game.session.remaining(), 64)


func test_jammed_level_continues_after_a_joker() -> void:
	start(1)
	assert_true(game.play_column(0))
	game._advance_carriers(1.0)
	var card: Control = game.get_node("HUD/Result")
	assert_true(card.visible)
	assert_true(card.get_node("Card/Content/Jokers/Pick").disabled, "Slot dolu")
	card.get_node("Card/Content/Jokers/Color").pressed.emit()
	assert_false(card.visible)
	game._aim.cancel()
	assert_true(card.visible, "Vazgeçince pencere geri gelir")
	card.get_node("Card/Content/Jokers/Color").pressed.emit()
	tap(game._board_cell_center(Vector2i(2, 6)))
	assert_false(card.visible)
	assert_eq(game.session.outcome, Result.CONTINUE)
	assert_eq(wallet.gold, 100)


func test_owned_slot_asks_before_use_and_costs_no_gold() -> void:
	start()
	game.choose_joker("slot")
	var dialog: Control = game.get_node("HUD/Purchase")
	assert_eq(dialog.get_node("Card/Rows/Buy").text, "Kullan")
	assert_eq(game.session.boxes.slots.size(), 2)
	dialog.get_node("Card/Rows/Buy").pressed.emit()
	assert_eq(game.session.boxes.slots.size(), 3)
	assert_eq(wallet.jokers.slot, 0)
	assert_eq(wallet.gold, 100)


func test_last_chance_is_offered_only_without_a_useful_joker() -> void:
	start(1)
	game.campaign_number = 1
	wallet.jokers = {"slot": 0, "pick": 2, "bomb": 1, "color": 0}
	assert_true(game.play_column(0))
	game._advance_carriers(1.0)
	var content: Control = game.get_node("HUD/Result/Card/Content")
	assert_true(content.get_node("Jokers").visible)
	assert_false(content.get_node("LastChance").visible)
	wallet.jokers.bomb = 0
	game._refresh_jokers()
	assert_false(content.get_node("Jokers").visible)
	assert_true(content.get_node("LastChance").visible)
	content.get_node("LastChance").pressed.emit()
	var rescue: Control = game.get_node("HUD/LuckRescue")
	assert_true(rescue.visible)
	assert_false("pick" in rescue._kinds, "Slot doluyken kutu seçilemez")
	game._handle_back()
	assert_false(rescue.visible)
	assert_true(wallet.can_rescue(1), "Vazgeçmek hakkı harcamaz")
	wallet.jokers.slot = 1
	game._on_rescued("slot")
	assert_eq(game.session.boxes.slots.size(), 2)
	assert_eq(wallet.jokers.slot, 0)
	assert_false(content.is_visible_in_tree())
	wallet.luck.rescued = 1
	game.load_level(game._level)
	assert_true(game.play_column(0))
	game._advance_carriers(1.0)
	assert_false(content.get_node("LastChance").visible)


func test_joker_buttons_fit_the_smallest_screen() -> void:
	start()
	game.set_deferred("size", Vector2(360, 640))
	await get_tree().process_frame
	await get_tree().process_frame
	var bar: Control = game.get_node("HUD/Boosters")
	for button in bar.get_children():
		var rect: Rect2 = button.get_global_rect()
		assert_gte(rect.position.x, 0.0)
		assert_lte(rect.end.x, 360.0)
		assert_lte(rect.end.y, 640.0)
		assert_gte(rect.size.x, 48.0)


func test_finished_columns_and_unusable_slots_close_their_gap() -> void:
	start(3)
	var middle: float = game.display_regions.board.get_center().x
	game.play_column(0)
	game.play_column(0)
	assert_true(game.session.boxes.columns[0].is_empty())
	game._close_gaps(1.0)
	assert_almost_eq(game.display_regions.boxes[1].get_center().x, middle, 0.01)
	assert_almost_eq(game.get_node("World/Boxes/Box_1_0").position.x, middle, 0.01)
	assert_eq(game.display_regions.slots.size(), 3, "Kutu beklerken boş slot yerinde kalır")
	assert_almost_eq(game.display_regions.slots[1].get_center().x, middle, 0.01)
	for i in 400:
		game._process(0.05)
		if game.session.boxes.slots.has(null):
			game.play_column(1)
		if not game.session.has_waiting_boxes() and game.session.boxes.slots.count(null) == 2:
			break
	game._close_gaps(1.0)
	var last: int = [0, 1, 2].filter(func(i): return game.session.boxes.slots[i] != null)[0]
	assert_almost_eq(game.display_regions.slots[last].get_center().x, middle, 0.01, "Son kutunun slotu ortaya kayar")


func test_link_stays_visible_while_the_mate_waits_below_the_visible_rows() -> void:
	start()
	var columns: Array = game.session.boxes.columns
	columns[0][0].merge({"special_type": "linked_box", "pair_id": "p"})
	columns[1].append({"color": "0", "remaining": 1, "special_type": "linked_box", "pair_id": "p"})
	columns[1].insert(0, {"color": "0", "remaining": 1})
	game.display_regions.depth = 2
	game._place_rows()
	game._refresh_boxes()
	var link := game.get_node("World/Boxes/Box_0_0/Link") as Line2D
	assert_true(link.visible)
	assert_not_null(link.gradient, "Görünmeyen eşe giden ip söner")
	assert_gt(link.points[1].x, link.points[0].x)
