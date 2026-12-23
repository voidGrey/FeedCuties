extends GutTest

const MenuScene = preload("res://scenes/menu.tscn")
const ShopScene = preload("res://scenes/shop.tscn")
const Looks = preload("res://src/looks.gd")


class Downloads extends "res://src/level_downloads.gd":
	var fail_write := false

	func _store(path: String, content: String) -> bool:
		return not fail_write and super._store(path, content)

	func _fetch(_path: String) -> Variant:
		return []


var wallet: Downloads
var shop: Control


func before_each() -> void:
	wallet = _wallet("user://shop-test-" + Crypto.new().generate_random_bytes(8).hex_encode())
	wallet.gold = 200
	wallet.jokers = Downloads.Jokers.gift(0)
	shop = ShopScene.instantiate()
	add_child_autofree(shop)
	shop.size = Vector2(320, 640)
	shop.open(wallet)


func after_each() -> void:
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


func _press(path: String) -> void:
	shop.get_node(path).pressed.emit()


func test_doors_open_their_page_and_back_returns_to_hub() -> void:
	watch_signals(shop)
	for door in {"JokerDoor": "Jokers", "SpeedDoor": "Speed", "LooksDoor": "Dressing"}:
		var page: String = {"JokerDoor": "Jokers", "SpeedDoor": "Speed", "LooksDoor": "Dressing"}[door]
		_press("%" + door)
		assert_true(shop.get_node("%" + page).visible)
		assert_false(shop.get_node("%Hub").visible)
		assert_signal_emitted_with_parameters(shop, "title_changed", [shop.TITLES[page]])
		assert_true(shop.back())
		assert_true(shop.get_node("%Hub").visible)
	assert_false(shop.back())


func test_menu_back_leaves_section_then_shop() -> void:
	var menu := MenuScene.instantiate()
	add_child_autofree(menu)
	menu.get_node("%Shop").pressed.emit()
	menu.get_node("%Store").get_node("%JokerDoor").pressed.emit()
	assert_eq(menu.get_node("%Title").text, "Jokerler")
	menu._handle_back()
	assert_eq(menu.get_node("%Title").text, "Mağaza")
	assert_true(menu.get_node("%Page").visible)
	menu.get_node("%Back").pressed.emit()
	assert_true(menu.get_node("%Home").visible)


func test_buys_several_jokers_within_balance() -> void:
	_press("%JokerDoor")
	var bottom := "%JokerRows/Bomb/Rows/Bottom/"
	assert_true(shop.get_node(bottom + "Less").disabled)
	for i in 6:
		_press(bottom + "More")
	assert_eq(shop.get_node(bottom + "Count").text, "4")
	assert_eq(shop.get_node(bottom + "Buy").text, "200")
	assert_true(shop.get_node(bottom + "More").disabled)
	_press(bottom + "Less")
	_press(bottom + "Buy")
	assert_eq(wallet.jokers.bomb, 3)
	assert_eq(wallet.gold, 50)
	assert_eq(shop.get_node(bottom + "Count").text, "1")
	assert_true(shop.get_node("%JokerRows/Color/Rows/Bottom/Buy").disabled)
	assert_false(wallet.buy_joker("bomb", 50, 0))
	assert_false(wallet.buy_joker("bomb", 50, 2))


func test_failed_save_keeps_gold_and_reports() -> void:
	wallet.fail_write = true
	_press("%JokerDoor")
	_press("%JokerRows/Pick/Rows/Bottom/Buy")
	assert_eq(wallet.gold, 200)
	assert_eq(wallet.jokers.pick, 0)
	assert_eq(shop.get_node("%Note").text, "Kaydedilemedi. Tekrar dene.")
	shop.back()
	_press("%LooksDoor")
	var room := shop.get_node("%Dressing")
	room.get_node("%Kinds/Hat").pressed.emit()
	room.get_node("%Items/bow").pressed.emit()
	room.get_node("%Buy").pressed.emit()
	assert_eq(wallet.looks, Looks.start())
	assert_true(shop.get_node("%Note").visible)


func test_speed_packs_follow_server_price_and_add_time() -> void:
	wallet.settings = {"price": 60, "seconds": 600, "easy": 20, "normal": 40, "hard": 70, "extreme": 100}
	_press("%SpeedDoor")
	var packs := shop.get_node("%Packs")
	var shown := packs.get_children().map(func(tile): return [tile.get_node("Rows/Time").text, tile.get_node("Rows/Buy").text])
	assert_eq(shown, [["5 dk", "30"], ["10 dk", "60"], ["30 dk", "120"]])
	packs.get_child(2).get_node("Rows/Buy").pressed.emit()
	assert_eq(wallet.seconds, 1800.0)
	assert_eq(wallet.gold, 80)
	assert_eq(shop.get_node("%TimeLeft").text, "30:00")
	assert_true(packs.get_child(2).get_node("Rows/Buy").disabled)
	# Yenilenen ekranda düğme tek paket satar.
	packs.get_child(0).get_node("Rows/Buy").pressed.emit()
	assert_eq(wallet.seconds, 2100.0)
	assert_eq(wallet.gold, 50)
	assert_false(wallet.buy({"seconds": 600, "price": 1}))


func test_look_is_tried_bought_worn_and_survives_restart() -> void:
	_press("%LooksDoor")
	var room := shop.get_node("%Dressing")
	assert_eq(room.get_node("%Buy").text, "Kullanımda")
	assert_false(room.get_node("%Trying").visible)
	room.get_node("%Kinds/Hat").pressed.emit()
	room.get_node("%Items/crown").pressed.emit()
	assert_true(room.get_node("%Trying").visible)
	assert_true(room.get_node("%Buy").disabled)
	room.get_node("%Items/bow").pressed.emit()
	assert_eq(wallet.looks.worn.hat, "no_hat")
	room.get_node("%Buy").pressed.emit()
	assert_eq(wallet.gold, 100)
	assert_eq(wallet.looks, {"owned": ["bow"], "worn": {"unit": "bee", "hat": "bow", "floor": "wood", "box": "cube", "party": "confetti"}})
	assert_false(wallet.buy_look("hat", "bow"))
	assert_false(wallet.wear("floor", "space"))
	room.get_node("%Items/no_hat").pressed.emit()
	assert_eq(wallet.looks.worn.hat, "no_hat")
	room.get_node("%Items/bow").pressed.emit()
	var again := _wallet(wallet.directory)
	again.start()
	assert_eq(again.looks, wallet.looks)
	assert_eq(again.gold, 100)


func test_bad_saved_looks_fall_back_to_free_items() -> void:
	assert_eq(Looks.parse(null), Looks.start())
	assert_eq(Looks.parse({"owned": 3, "worn": []}), Looks.start())
	var parsed := Looks.parse({"owned": ["space", "gone", 5], "worn": {"hat": "crown", "floor": "space", "party": 7}})
	assert_eq(parsed, {"owned": ["space"], "worn": {"unit": "bee", "hat": "no_hat", "floor": "space", "box": "cube", "party": "confetti"}})


func test_item_ids_are_unique_and_only_first_item_is_free() -> void:
	var seen := {}
	for kind in Looks.KINDS:
		for id in Looks.ITEMS[kind]:
			assert_false(seen.has(id), id)
			seen[id] = true
			assert_eq(Looks.ITEMS[kind][id].price == 0, id == Looks.default_id(kind), id)


func test_game_shows_worn_looks() -> void:
	wallet.looks = {"owned": ["dragon", "bow", "space", "cat", "stars"],
		"worn": {"unit": "dragon", "hat": "bow", "floor": "space", "box": "cat", "party": "stars"}}
	var game := preload("res://scenes/main.tscn").instantiate()
	game.campaign = wallet
	add_child_autofree(game)
	assert_eq(game.get_node("Wood").texture, Looks.ITEMS.floor.space.art)
	assert_eq(game.get_node("HUD/Level").get_theme_color("font_color"), Looks.DARK_FLOOR_TEXT)
	var box := game.get_node("World/Boxes/Box_0_0") as Sprite2D
	assert_eq(box.texture, Looks.ITEMS.box.cat.art)
	assert_eq(box.get_node("Top").texture, Looks.ITEMS.box.cat.top)
	assert_eq(game._victory.party, Looks.ITEMS.party.stars.art)


func test_pages_fit_smallest_portrait_screen() -> void:
	var parent := Control.new()
	add_child_autofree(parent)
	var menu := MenuScene.instantiate() as Control
	parent.add_child(menu)
	parent.size = Vector2(360, 640)
	menu.get_node("%Shop").pressed.emit()
	var store := menu.get_node("%Store")
	menu.get_node("%Amount").text = "123456"
	for door in ["JokerDoor", "SpeedDoor", "LooksDoor"]:
		store.get_node("%" + door).pressed.emit()
		await get_tree().process_frame
		await get_tree().process_frame
		assert_eq(menu.get_node("%Page").size, Vector2(360, 640), door)
		store.back()
