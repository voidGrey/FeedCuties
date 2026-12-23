extends GutTest
## Kaydırılan alanlar telefonda parmakla kaymalı. Godot tekerleği yakalayan öğelerden geçirir,
## dokunmayı geçirmez. Bu yüzden tekerlekle çalışan bir liste telefonda takılabilir.

const PopupScene := preload("res://scenes/luck_popup.tscn")
const AlbumScene := preload("res://scenes/album.tscn")
const DressingRoom := preload("res://scenes/dressing_room.tscn")
const Downloads := preload("res://src/level_downloads.gd")
const LuckState := preload("res://src/core/luck/luck_state.gd")

var phone: SubViewport


func before_each() -> void:
	# Masaüstünde dokunmatik ekran yok. Bu ayar Godot'ya ekranı dokunmatik gösterir.
	Input.emulate_touch_from_mouse = true
	phone = SubViewport.new()
	phone.size = Vector2i(360, 640)
	add_child_autofree(phone)


func after_each() -> void:
	Input.emulate_touch_from_mouse = false


# Android'in yaptığı gibi her dokunuş, fare karşılığıyla birlikte gelir.
func _touch(at: Vector2, pressed: bool) -> void:
	var mouse := InputEventMouseButton.new()
	mouse.device = InputEvent.DEVICE_ID_EMULATION
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = pressed
	mouse.position = at
	phone.push_input(mouse, true)
	var touch := InputEventScreenTouch.new()
	touch.pressed = pressed
	touch.position = at
	phone.push_input(touch, true)


func _drag(from: Vector2, by: Vector2) -> void:
	_touch(from, true)
	for i in 10:
		var motion := InputEventMouseMotion.new()
		motion.device = InputEvent.DEVICE_ID_EMULATION
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		motion.position = from + by * (i + 1) / 10
		motion.relative = by / 10
		phone.push_input(motion, true)
		var drag := InputEventScreenDrag.new()
		drag.position = motion.position
		drag.relative = motion.relative
		phone.push_input(drag, true)
		await get_tree().process_frame
	_touch(from + by, false)


func _assert_popup_scrolls(popup: Control, page: String) -> void:
	await wait_process_frames(3)
	var scroll: ScrollContainer = popup.get_node("Center/Card/Rows/Scroll")
	var list: Control = scroll.get_node("List")
	# Kısa ekranda kalmış gibi, her sayfa kaydırılacak kadar daraltılır.
	scroll.custom_minimum_size.y = minf(scroll.size.y, list.size.y - 80)
	await wait_process_frames(2)
	var row: Control = list.get_child(1)
	await _drag(row.get_global_rect().get_center(), Vector2(0, -60))
	assert_gt(scroll.scroll_vertical, 30, page + " parmakla kaymıyor")


func test_luck_pages_scroll_with_a_finger() -> void:
	var popup := PopupScene.instantiate()
	phone.add_child(popup)
	var state := LuckState.start()
	popup.open_guide(state)
	for page in 3:
		await _assert_popup_scrolls(popup, "Anlatım %d" % (page + 1))
		popup.get_node("Center/Card/Rows/Close").pressed.emit()
	popup.open_bag(state)
	await _assert_popup_scrolls(popup, "Makinem")
	popup.open_book(state)
	await _assert_popup_scrolls(popup, "Üçlüler")


func test_dragging_a_choice_scrolls_without_picking_it() -> void:
	var popup := PopupScene.instantiate()
	phone.add_child(popup)
	watch_signals(popup)
	var state := LuckState.start()
	state.options = ["cookie", "flower", "mushroom"]
	popup.open_choice("picture", state)
	await _assert_popup_scrolls(popup, "Seçim")
	await wait_seconds(0.4)
	assert_signal_not_emitted(popup, "chosen")


func test_choice_is_picked_by_a_slightly_moving_tap() -> void:
	var popup := PopupScene.instantiate()
	phone.add_child(popup)
	watch_signals(popup)
	var state := LuckState.start()
	state.options = ["cookie", "flower", "mushroom"]
	popup.open_choice("picture", state)
	await wait_seconds(0.4)
	var row: Control = popup.get_node("Center/Card/Rows/Scroll/List").get_child(1)
	await _drag(row.get_global_rect().get_center(), Vector2(2, -4))
	await wait_seconds(0.4)
	assert_signal_emitted_with_parameters(popup, "chosen", [1])


func test_dressing_room_shelf_scrolls_and_taps() -> void:
	var wallet := Downloads.new()
	wallet.directory = "user://touch-test"
	add_child_autofree(wallet)
	var room := DressingRoom.instantiate()
	phone.add_child(room)
	room.size = phone.size
	room.open(wallet)
	await wait_process_frames(3)
	var shelf: ScrollContainer = room.get_node("%Shelf")
	await _drag(shelf.get_global_rect().get_center(), Vector2(-120, 0))
	assert_gt(shelf.scroll_horizontal, 60, "Süsleme rafı parmakla kaymıyor")
	await wait_seconds(0.5)
	var tile: Button = room.get_node("%Items").get_child(2)
	watch_signals(tile)
	shelf.scroll_horizontal = int(tile.position.x) - 60
	await wait_process_frames(2)
	await _drag(tile.get_global_rect().get_center(), Vector2(4, 2))
	assert_signal_emitted(tile, "pressed", "Titreyen parmakla dokunuş kayboluyor")


func test_album_scrolls_with_a_finger() -> void:
	var album := AlbumScene.instantiate()
	phone.add_child(album)
	album.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in 12:
		var tile: Button = album.get_node("%Tile").duplicate()
		tile.show()
		album.get_node("%Tiles").add_child(tile)
	await wait_process_frames(3)
	var scroll: ScrollContainer = album.get_node("%Scroll")
	await _drag(scroll.get_global_rect().get_center(), Vector2(0, -120))
	assert_gt(scroll.scroll_vertical, 60, "Albüm parmakla kaymıyor")
