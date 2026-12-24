extends GutTest

class Downloads extends "res://src/level_downloads.gd":
	var calls := []
	var replies := []
	var offers := []
	var fail_write := false

	func _store(path: String, content: String) -> bool:
		return not fail_write and super._store(path, content)

	func _fetch_settings() -> Variant:
		return offers.pop_front()

	func _fetch(path: String) -> Variant:
		calls.append(path)
		return replies.pop_front()


var downloads: Downloads


func before_each() -> void:
	downloads = Downloads.new()
	downloads.directory = "user://pack-test-" + Crypto.new().generate_random_bytes(8).hex_encode()
	# Testler harcama ve ödülü sıfır bakiyeden sayar.
	downloads.gold = 0
	downloads.jokers = Downloads.Jokers.gift(0)
	add_child_autofree(downloads)


func after_each() -> void:
	var dir := DirAccess.open(downloads.directory)
	if dir:
		for file in dir.get_files():
			dir.remove(file)
		DirAccess.remove_absolute(downloads.directory)


func row(n: int, revision := 1) -> Dictionary:
	return {"n": n, "revision": revision, "path": "%032x.json" % n}


func doc(title: String) -> Dictionary:
	return {"version": 1, "name": title, "palette": ["ff0000"], "cells": [[0]],
		"columns": [[{"color": 0, "remaining": 1}]], "slots": 1, "visible": 1}


func test_packs_only_prefetch_at_threshold() -> void:
	assert_eq(Downloads.packs(1), [1])
	assert_eq(Downloads.packs(89), [1])
	assert_eq(Downloads.packs(90), [1, 101])
	assert_eq(Downloads.packs(100), [1, 101])
	assert_eq(Downloads.packs(101), [101])
	assert_eq(Downloads.packs(189), [101])
	assert_eq(Downloads.packs(190), [101, 201])
	downloads.current = 89
	downloads.replies = [[], []]
	downloads.start()
	assert_true(downloads.calls[0].contains("n=gte.89&n=lte.100"))
	assert_true(downloads.complete(89))
	assert_true(downloads.calls[1].contains("n=gte.101&n=lte.200"))
	assert_false(downloads.complete(89))
	assert_true(downloads.complete(90))
	assert_eq(downloads.calls.size(), 2)


func test_partial_download_resumes_and_offline_restart_keeps_progress() -> void:
	var page := [row(1), row(2)]
	downloads.replies = [page, doc("Bir"), null]
	downloads.start()
	assert_true(downloads.failed)
	assert_eq(downloads.playable().name, "Bir")
	downloads.replies = [page, doc("İki")]
	await downloads.sync_levels()
	assert_eq(downloads.calls.size(), 5)
	assert_true(downloads.calls.back().ends_with(row(2).path))
	assert_true(downloads.complete(1))
	var offline := Downloads.new()
	add_child_autofree(offline)
	offline.directory = downloads.directory
	offline.replies = [null]
	offline.start()
	assert_eq(offline.current, 2)
	assert_eq(offline.playable().name, "İki")


func test_invalid_update_preserves_cache_and_withdrawal_removes_it() -> void:
	downloads.replies = [[row(1)], doc("Eski"), [row(1, 2)], {}, [row(1, 2)], doc("Yeni"), []]
	downloads.start()
	await downloads.sync_levels(true)
	assert_eq(downloads.playable().name, "Eski")
	await downloads.sync_levels(true)
	assert_eq(downloads.playable().name, "Yeni")
	await downloads.sync_levels(true)
	assert_true(downloads.playable().is_empty())


func test_reject_out_of_range_and_invalid_path() -> void:
	var bad := row(1)
	bad.path = "../bad.json"
	downloads.replies = [[row(101)], [bad]]
	downloads.start()
	assert_true(downloads.failed)
	await downloads.sync_levels()
	assert_true(downloads.failed)
	assert_eq(downloads.calls.size(), 2)


func test_win_advances_once_and_continue_opens_cached_level() -> void:
	downloads.replies = [[row(1), row(2)], doc("Bir"), doc("İki")]
	downloads.start()
	var game := preload("res://scenes/main.tscn").instantiate()
	game.campaign = downloads
	game.campaign_number = 1
	game.starting_level = downloads.playable()
	add_child_autofree(game)
	game.set_process(false)
	assert_true(game.play_column(0))
	assert_eq(game.get_node("HUD/Speed").text, "▶▶ 3×  ∞")
	game._advance_carriers(5.0)
	assert_eq(downloads.current, 2)
	game._refresh_boxes()
	assert_eq(downloads.current, 2)
	assert_eq(downloads.gold, 20)
	game.get_node("HUD/Result/Card/Content/Retry").pressed.emit()
	assert_true(game.get_node("HUD/LuckMachine").visible)
	assert_eq(downloads.luck.spins, 2)
	game.get_node("HUD/LuckMachine").leave()
	assert_true(game.get_node("HUD/LuckMachine").visible, "XP dolarken çıkılmaz")
	await wait_until(func(): return not game.get_node("HUD/LuckMachine")._busy, 3.0)
	game._handle_back()
	assert_eq(downloads.luck.spins, 2, "Kullanılmayan haklar kalır")
	assert_eq(game.level_name, "İki")
	assert_eq(game.campaign_number, 2)
	assert_eq(game.get_node("HUD/Speed").text, "▶▶ 1×  00:00")
	assert_eq(downloads.calls.size(), 3)


func test_progress_migrates_and_reward_and_purchases_survive_restart() -> void:
	assert_true(downloads._store(downloads.directory + "/progress", "7"))
	downloads.replies = [[]]
	downloads.start()
	assert_eq(downloads.current, 7)
	assert_eq(downloads.gold, 0)
	assert_false(downloads.buy(downloads.settings))
	assert_true(downloads.complete(7, 3))
	assert_false(downloads.complete(7, 3))
	assert_eq(downloads.gold, 100)
	assert_true(downloads.buy(downloads.settings))
	assert_true(downloads.buy(downloads.settings))
	downloads.consume(0.25)
	downloads.flush_time()
	var next := Downloads.new()
	add_child_autofree(next)
	next.directory = downloads.directory
	next.replies = [[]]
	next.start()
	assert_eq(next.current, 8)
	assert_eq(next.seconds, 1199.75)
	assert_eq(next.gold, 0)


func test_new_player_starts_with_gold_and_saved_balance_is_kept() -> void:
	var fresh := Downloads.new()
	add_child_autofree(fresh)
	fresh.directory = downloads.directory
	fresh.replies = [[]]
	assert_eq(fresh.gold, 100)
	assert_eq(fresh.jokers, {"slot": 1, "pick": 1, "bomb": 1, "color": 1})
	assert_true(fresh.use_joker("pick"))
	assert_false(fresh.use_joker("pick"))
	var again := Downloads.new()
	add_child_autofree(again)
	again.directory = downloads.directory
	again.replies = [[]]
	again.start()
	assert_eq(again.gold, 100)
	assert_eq(again.jokers, {"slot": 1, "pick": 0, "bomb": 1, "color": 1})


func test_win_card_shows_the_reward_and_menu_button() -> void:
	downloads.replies = [[row(1)], doc("Bir")]
	downloads.start()
	var game := preload("res://scenes/main.tscn").instantiate()
	game.campaign = downloads
	game.campaign_number = 1
	game.starting_level = downloads.playable()
	add_child_autofree(game)
	game.set_process(false)
	assert_true(game.play_column(0))
	game._advance_carriers(5.0)
	var card := game.get_node("HUD/Result/Card") as Control
	assert_false(card.is_visible_in_tree())
	await wait_for_signal(game._victory.finished, 4.0)
	assert_true(card.is_visible_in_tree())
	assert_true(game._victory.visible)
	assert_eq(card.get_node("Content/Title").text, "Kazandın")
	assert_eq(card.get_node("Content/Reward/Amount").text, "+20")
	assert_true(card.get_node("Content/Menu").visible)
	assert_lte(card.position.y + card.size.y, game.size.y)
	assert_eq(downloads.gold, 20)
	game.load_level(game._level)
	assert_false(card.is_visible_in_tree())
	assert_false(game._victory.visible)


func test_save_failure_keeps_both_balances_and_level() -> void:
	downloads.gold = 70
	downloads.seconds = 3.5
	downloads.fail_write = true
	assert_false(downloads.buy(downloads.settings))
	assert_false(downloads.complete(1))
	assert_eq(downloads.gold, 70)
	assert_eq(downloads.seconds, 3.5)
	assert_eq(downloads.current, 1)


func test_daily_settings_keep_last_good_offer_and_existing_time() -> void:
	downloads.seconds = 12.5
	var old := downloads.settings
	var offer := old.duplicate()
	offer.price = 60
	downloads.offers = [[offer], [{"price": 1}], null]
	downloads.refresh_settings(100)
	downloads.refresh_settings(86499)
	assert_eq(downloads.offers.size(), 2)
	downloads.settings = old
	downloads.refresh_settings(86500)
	assert_eq(downloads.settings.price, 60)
	downloads.refresh_settings(86501)
	assert_eq(downloads.offers.size(), 1)
	downloads.refresh_settings(172900)
	assert_eq(downloads.settings.price, 60)
	assert_eq(downloads.seconds, 12.5)
	downloads.gold = 100
	assert_false(downloads.buy(old))


func test_modal_cancel_confirm_once_pause_and_fractional_expiry() -> void:
	var game := preload("res://scenes/main.tscn").instantiate()
	game.campaign = downloads
	add_child_autofree(game)
	game.set_process(false)
	var dialog := game.get_node("HUD/Purchase")
	var buy := dialog.get_node("Card/Rows/Buy")
	downloads.gold = 100
	game._cycle_speed()
	assert_true(dialog.visible)
	assert_false(game.play_column(0))
	dialog.get_node("Card/Rows/Cancel").pressed.emit()
	assert_eq(downloads.gold, 100)
	game._cycle_speed()
	buy.pressed.emit()
	buy.pressed.emit()
	assert_eq(downloads.gold, 50)
	game._process(1.0)
	assert_eq(downloads.seconds, 599.0)
	game.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	game._process(2.0)
	game.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	get_tree().paused = true
	game._process(2.0)
	get_tree().paused = false
	dialog.open(downloads)
	game._process(2.0)
	dialog.hide()
	assert_eq(downloads.seconds, 599.0)
	downloads.seconds = 0.25
	game._process(1.0)
	assert_eq(downloads.seconds, 0.0)
	assert_eq(game.get_node("HUD/Speed").text, "▶▶ 1×  00:00")


func test_only_successful_last_selection_stops_manual_charge() -> void:
	var game := preload("res://scenes/main.tscn").instantiate()
	game.campaign = downloads
	downloads.seconds = 5.0
	add_child_autofree(game)
	game.set_process(false)
	game._cycle_speed()
	assert_false(game.play_column(99))
	assert_true(game.play_column(0))
	assert_true(game.play_column(1))
	assert_false(game.play_column(2))
	game._process(0.1)
	assert_almost_eq(downloads.seconds, 4.9, 0.001)
	game.load_level(preload("res://src/core/level_json.gd").to_level(doc("Son")))
	game._cycle_speed()
	assert_true(game.play_column(0))
	assert_eq(game.get_node("HUD/Speed").text, "▶▶ 3×  ∞")
	game._process(1.0)
	assert_almost_eq(downloads.seconds, 4.9, 0.001)
	assert_eq(downloads.gold, 0)


func _slot_game() -> Control:
	var game := preload("res://scenes/main.tscn").instantiate()
	game.campaign = downloads
	game.starting_level = preload("res://src/core/level_data.gd").FIXED_EXAMPLE
	return game


func test_extra_slot_joker_rescues_jam_once() -> void:
	var game := _slot_game()
	downloads.gold = 110
	downloads.seconds = 3.5
	downloads.jokers.slot = 1
	add_child_autofree(game)
	game.set_process(false)
	assert_true(game.play_column(1))
	game._advance_carriers(1.0)
	var rescue: Button = game.get_node("HUD/Result/Card/Content/Jokers/Slot")
	assert_true(rescue.is_visible_in_tree())
	rescue.pressed.emit()
	var dialog := game.get_node("HUD/Purchase")
	var buy: Button = dialog.get_node("Card/Rows/Buy")
	assert_eq(dialog.get_node("Card/Rows/Title").text, "Ek slot")
	dialog.get_node("Card/Rows/Cancel").pressed.emit()
	assert_eq(downloads.jokers.slot, 1)
	assert_eq(game.session.boxes.slots.size(), 1)
	rescue.pressed.emit()
	buy.pressed.emit()
	buy.pressed.emit()
	assert_eq(downloads.jokers.slot, 0)
	assert_eq(downloads.seconds, 3.5)
	assert_eq(game.session.boxes.slots.size(), 2)
	assert_eq(game.display_regions.slots.size(), 2)
	assert_true(game.has_node("World/Slots/Base_1"))
	assert_false(game.get_node("HUD/Result").visible)
	assert_true(game.play_column(0))
	for step in 40:
		game._advance_carriers(0.25)
	assert_eq(game.session.outcome, LevelOutcome.Result.WIN)
	assert_false(rescue.is_visible_in_tree())
	game.load_level(game._level)
	assert_eq(game.session.boxes.slots.size(), 1)


func test_extra_slot_keeps_the_joker_when_refused() -> void:
	var game := _slot_game()
	downloads.jokers.slot = 9
	add_child_autofree(game)
	game.set_process(false)
	var dialog := game.get_node("HUD/Purchase")
	var buy: Button = dialog.get_node("Card/Rows/Buy")
	downloads.fail_write = true
	game.choose_joker("slot")
	buy.pressed.emit()
	assert_eq(downloads.jokers.slot, 9)
	assert_eq(game.session.boxes.slots.size(), 1)
	downloads.fail_write = false
	dialog.hide()
	for step in 8:
		game.choose_joker("slot")
		buy.pressed.emit()
	assert_eq(game.session.boxes.slots.size(), game.GAME_SETTINGS.max_slots)
	assert_eq(downloads.jokers.slot, 3)
	assert_false(game.can_use_joker("slot"))
	await get_tree().process_frame
	for height in [640, 800]:
		game.size = Vector2(360, height)
		await get_tree().process_frame
		for i in game.display_regions.slots.size():
			var rect: Rect2 = game.display_regions.slots[i]
			assert_true(rect.position.x >= 0 and rect.end.x <= 360)
			assert_gte(rect.size.x, 40.0)
			if i > 0:
				assert_false(rect.intersects(game.display_regions.slots[i - 1]))


func test_slot_added_while_carriers_move_does_not_strand_them() -> void:
	var game := _slot_game()
	downloads.jokers.slot = 1
	add_child_autofree(game)
	game.set_process(false)
	assert_true(game.play_column(0))
	game._advance_carriers(0.1)
	game.choose_joker("slot")
	game.get_node("HUD/Purchase/Card/Rows/Buy").pressed.emit()
	assert_eq(downloads.jokers.slot, 0)
	assert_true(game.play_column(1))
	for step in 40:
		game._advance_carriers(0.25)
	assert_eq(game.session.outcome, LevelOutcome.Result.WIN)


func test_workshop_preview_has_no_jokers() -> void:
	var game := _slot_game()
	game.setup_preview(game.starting_level)
	downloads.gold = 100
	add_child_autofree(game)
	assert_false(game.can_use_joker("slot"))
	game.choose_joker("slot")
	assert_false(game.get_node("HUD/Purchase").visible)


func test_backup_restores_progress_and_rejects_broken_files() -> void:
	downloads.current = 7
	downloads.gold = 345
	downloads.jokers.bomb = 3
	var text: String = downloads.export_save()
	downloads.current = 1
	downloads.gold = 0
	downloads.jokers.bomb = 0
	downloads.replies = [[]]
	assert_true(downloads.import_save(text))
	assert_eq([downloads.current, downloads.gold, downloads.jokers.bomb], [7, 345, 3])
	assert_eq(FileAccess.get_file_as_string(downloads.directory + "/progress"), downloads.export_save())
	for broken in ["", "{", "[]", '{"level":0,"gold":1,"seconds":0}']:
		assert_false(downloads.import_save(broken))
	downloads.fail_write = true
	assert_false(downloads.import_save('{"level":2,"gold":9,"seconds":0}'))
	assert_eq([downloads.current, downloads.gold], [7, 345])


func test_backup_panel_round_trips_a_file() -> void:
	var panel: Node = add_child_autofree(preload("res://scenes/save_backup.tscn").instantiate())
	panel.setup(downloads)
	DirAccess.make_dir_recursive_absolute(downloads.directory)
	var path: String = downloads.directory + "/backup.json"
	downloads.gold = 88
	panel.save_to(path)
	downloads.gold = 0
	downloads.replies = [[]]
	panel.load_from(path)
	assert_eq(downloads.gold, 88)
