extends GutTest

const MachineScene := preload("res://scenes/luck_machine.tscn")
const RescueScene := preload("res://scenes/luck_rescue.tscn")


class Downloads extends "res://src/level_downloads.gd":
	var fail_write := false

	func _store(path: String, content: String) -> bool:
		return not fail_write and super._store(path, content)

	func _fetch(_path: String) -> Variant:
		return []


var wallet: Downloads


func before_each() -> void:
	wallet = _wallet("user://luck-test-" + Crypto.new().generate_random_bytes(8).hex_encode())
	wallet._rng.seed = 5
	wallet.luck.guide = 1


func after_each() -> void:
	Engine.time_scale = 1.0
	var dir := DirAccess.open(wallet.directory)
	if dir:
		for file in dir.get_files():
			dir.remove(file)
		DirAccess.remove_absolute(wallet.directory)


func _wallet(directory: String) -> Downloads:
	var result := Downloads.new()
	result.directory = directory
	add_child_autofree(result)
	return result


func _machine() -> Control:
	var machine := MachineScene.instantiate()
	add_child_autofree(machine)
	return machine


func _saved() -> Downloads:
	var again := _wallet(wallet.directory)
	again.start()
	return again


func test_win_saves_reward_xp_and_spins_together() -> void:
	assert_true(wallet.complete(1, 1, 80))
	assert_eq(wallet.gold, 140)
	assert_eq(wallet.luck.level, 2)
	assert_eq(wallet.luck.spins, 2)
	wallet.fail_write = true
	var before := wallet.luck.duplicate(true)
	assert_false(wallet.complete(2, 1, 80))
	assert_false(wallet.choose_luck(0))
	assert_eq(wallet.luck, before)
	wallet.fail_write = false
	assert_true(wallet.choose_luck(0))
	wallet.fail_write = true
	before = wallet.luck.duplicate(true)
	assert_eq(wallet.spin_luck(), {})
	assert_eq(wallet.luck, before)
	assert_eq(_saved().luck, before)


func test_spin_result_is_saved_before_it_is_shown() -> void:
	wallet.complete(1)
	var gold := wallet.gold
	var machine := _machine()
	machine.open(wallet)
	machine.get_node("%Go").pressed.emit()
	assert_true(machine._busy)
	assert_eq(wallet.luck.spins, 1)
	var again := _saved()
	assert_eq(again.luck, wallet.luck)
	assert_eq(again.jokers, wallet.jokers)
	assert_eq(machine.get_node("%Gold").text, str(gold), "Gold uçan paralarla birlikte artar")
	machine.get_node("%Go").pressed.emit()
	assert_eq(wallet.luck.spins, 1, "Çevirme sürerken ikinci kez çevrilmez")
	machine.leave()
	assert_true(machine.visible)


func test_whole_tour_plays_to_the_chest() -> void:
	Engine.time_scale = 12.0
	wallet.luck.step = 4
	wallet.luck.picks = []
	wallet.complete(1, 0, 70)
	var machine := _machine()
	watch_signals(machine)
	machine.open(wallet, 70)
	var popup := machine.get_node("%Popup")
	var saw_chest := false
	for i in 900:
		await get_tree().process_frame
		if popup.visible:
			var close: Button = popup.get_node("Center/Card/Rows/Close")
			if close.visible:
				saw_chest = true
				if not close.disabled:
					close.pressed.emit()
			else:
				var option: Button = popup.get_node("Center/Card/Rows/Scroll/List").get_child(0)
				if not option.disabled:
					option.pressed.emit()
		elif not machine._busy and wallet.Luck.next(wallet.luck).is_empty():
			break
		elif not machine.get_node("%Go").disabled:
			machine.get_node("%Go").pressed.emit()
	assert_true(saw_chest)
	assert_eq(wallet.luck.step, 0)
	assert_eq(wallet.luck.tours, 1)
	assert_eq(machine.get_node("%Gold").text, str(wallet.gold))
	assert_eq(machine.get_node("%StepText").text, "Sandığa 5 bölüm kaldı")
	machine.get_node("%Go").pressed.emit()
	assert_signal_emitted_with_parameters(machine, "closed", [true])


func test_pending_choice_survives_leaving() -> void:
	wallet.complete(1, 0, 70)
	var options: Array = wallet.luck.options.duplicate()
	var machine := _machine()
	watch_signals(machine)
	machine.open(wallet)
	assert_true(machine.get_node("%Popup").visible)
	machine.leave()
	assert_signal_emitted_with_parameters(machine, "closed", [false])
	assert_eq(_saved().luck.options, options)


func test_guide_opens_by_itself_only_once() -> void:
	wallet.luck.guide = 0
	wallet.complete(1)
	var machine := _machine()
	machine.open(wallet)
	var popup := machine.get_node("%Popup")
	var title: Label = popup.get_node("Center/Card/Rows/Title")
	var titles := []
	for i in 3:
		assert_true(popup.visible)
		titles.append(title.text)
		popup.get_node("Center/Card/Rows/Close").pressed.emit()
	assert_eq(titles, ["Şans makinesi", "Sandık ne zaman açılır?", "Makineni güçlendir"])
	assert_false(popup.visible)
	assert_eq(_saved().luck.guide, 1)
	machine.open(wallet)
	assert_false(popup.visible)
	machine.get_node("%Help").pressed.emit()
	assert_true(popup.visible)
	machine.leave()
	assert_false(popup.visible, "Geri tuşu sayfa çevirmez, anlatımı kapatır")
	assert_true(machine.visible)


func test_info_pages_open_and_close() -> void:
	wallet.luck.book = ["picnic"]
	wallet.luck.parts = ["gear"]
	var machine := _machine()
	machine.open(wallet)
	for page in ["%Bag", "%Book"]:
		machine.get_node(page).pressed.emit()
		assert_true(machine.get_node("%Popup").visible)
		assert_gt(machine.get_node("%Popup/Center/Card/Rows/Scroll/List").get_child_count(), 4)
		machine.leave()
		assert_false(machine.get_node("%Popup").visible)
		assert_true(machine.visible)


func test_rescue_joker_ignores_the_pocket_limit_and_is_saved() -> void:
	var rescue := RescueScene.instantiate()
	add_child_autofree(rescue)
	watch_signals(rescue)
	wallet.jokers.bomb = 3
	# Kazandıran ilk tohum bulunur.
	var probe := RandomNumberGenerator.new()
	for i in 60:
		probe.seed = i
		if not wallet.Luck.rescue(wallet.Luck.start(), 1, ["bomb"], probe).kind.is_empty():
			wallet._rng.seed = i
			break
	Engine.time_scale = 10.0
	rescue.open(wallet, 1, ["bomb"])
	rescue.get_node("%Spin").pressed.emit()
	assert_eq(wallet.jokers.bomb, 4)
	assert_eq(_saved().jokers.bomb, 4)
	assert_false(wallet.can_rescue(1))
	# Süre hızlandırılmış oyun saatiyledir, yavaş makinede de yetmeli.
	await wait_for_signal(rescue.finished, 100.0)
	assert_signal_emitted_with_parameters(rescue, "finished", ["bomb"])


func test_old_save_gets_welcome_spins_and_keeps_its_jokers() -> void:
	DirAccess.make_dir_recursive_absolute(wallet.directory)
	var file := FileAccess.open(wallet.directory + "/progress", FileAccess.WRITE)
	file.store_string(JSON.stringify({"level": 5, "gold": 90, "seconds": 4.0, "jokers": {"slot": 7, "pick": 0, "bomb": 1, "color": 2}}))
	file.close()
	wallet.start()
	assert_eq(wallet.luck.spins, wallet.Luck.WELCOME_SPINS)
	assert_eq(wallet.jokers.slot, 7)
	assert_eq(wallet.gold, 90)


func test_screens_fit_the_smallest_phone() -> void:
	var parent := Control.new()
	add_child_autofree(parent)
	parent.size = Vector2(360, 640)
	var machine := MachineScene.instantiate()
	parent.add_child(machine)
	wallet.luck.upgrades = {"shelf": 1, "window": 1}
	wallet.luck.level = 22
	wallet.gold = 123456
	wallet.luck.picks = ["picture"]
	wallet.luck.options = ["mushroom", "bomb", "color", "flower"]
	machine.open(wallet)
	await wait_physics_frames(4)
	var screen := Rect2(0, 0, 360, 640)
	for path in ["%Back", "%Help", "%Purse", "%Go", "%Bag", "%Book", "%Pocket", "%Tour", "%Popup/Center/Card"]:
		assert_true(screen.encloses(machine.get_node(path).get_global_rect()), path)
	assert_gt(machine.get_node("%Cabinet").scale.x, 0.5)
	assert_eq(machine.get_node("%Cabinet").reels.size(), 4)
