extends Control

const GAME_SETTINGS := preload("res://config/game_settings.tres")

const LevelSessionModel = preload("res://src/core/level_session.gd")
const LevelDataModel = preload("res://src/core/level_data.gd")
const GridPathsModel = preload("res://src/core/grid_paths.gd")
const Motion := preload("res://src/motion.gd")
const EncounterRecords = preload("res://src/core/encounter_records.gd")
const MUTED := Color("#817e91")
const BOX_COLORS := {"red": Color("#ff515e"), "blue": Color("#3199ff")}
const ENCOUNTERS_PATH := "user://special_encounters.json"

var session: LevelSession
var level_name := ""
var campaign_number := 0
const Campaign := preload("res://src/level_downloads.gd")
var campaign: Campaign
var starting_level: Dictionary = LevelDataModel.PLAYABLE_EXAMPLE
@export_file("*.json") var level_file := ""
var display_regions: Dictionary = {}
const CUBE := preload("res://art/cube.png")
const Bee := preload("res://src/bee.gd")
const Effects := preload("res://src/effects.gd")
const Victory := preload("res://src/victory.gd")
const WOOD_BITS := [Color("c98a50"), Color("a56a3a"), Color("7a4a2b")]
## Arkada bekleyen kutular rengini korur, öndekinden küçük görünür.
const WAITING_SCALE := 0.84
const FLIGHT_SECONDS := 0.32
const HIDDEN_BOX := preload("uid://cjsajsvpi0sdd")
var _flights := {}
const PIT := preload("res://art/pit.svg")
var _level: Dictionary
var _delivered := 0
@onready var _result := $HUD/Result
@onready var _content := $HUD/Result/Card/Content
@onready var _effects: Effects = $World/Effects
@onready var _coach := $HUD/Coach
var _victory := Victory.new()
## Bu bölümden kazanılan gold.
var _earned := 0
var _carrier_motion: Dictionary = {}
var _cooldowns := {}
const CARRIER_STEP_SECONDS := 0.35
var _manual := false
const PREVIEW_SPEEDS := [1, 2, 3, 5, 8, 10]
var _preview_index := -1
var _free := false
var _background := false
const KeyBadge = preload("res://src/key_badge.gd")
const BoardView = preload("res://src/board_view.gd")
const MachineView = preload("res://src/machine_view.gd")
const REFILL_SECONDS := 0.24
## Yeni kaynağı henüz yolda olan hücreler ve bekleyen uçuş sayısı.
var _incoming := {}
const HAMMER := preload("res://art/hammer.svg")
const STRIKE_SECONDS := 0.45
const STRIKE_GAP := 0.2
## Kuralları işlenmiş, vuruşu henüz ekranda tamamlanmamış çekiçler.
var _strikes: Array[Dictionary] = []
var _encounter_records: Dictionary = {}
var encounter_records_path := ENCOUNTERS_PATH
@onready var _purchase := $HUD/Purchase
@onready var _pause_menu := $HUD/PauseMenu
@onready var _speed: Button = $HUD/Speed
@onready var _slot_rescue: Button = $HUD/Result/Card/Content/ExtraSlot


func setup_preview(level: Dictionary) -> void:
	starting_level = level
	_preview_index = 0


func _ready() -> void:
	if _preview_index < 0:
		_load_encounter_records()
	$FirstEncounter.answered.connect(_on_first_encounter_answered)
	if not campaign:
		campaign = LevelDownloads
	_purchase.bought.connect(_cycle_speed)
	_speed.pressed.connect(_cycle_speed)
	_purchase.slot_bought.connect(_add_slot)
	_slot_rescue.pressed.connect(_offer_slot)
	# Atölye önizlemesinin dönecek menüsü yoktur, penceresi kapatılır.
	$HUD/Pause.visible = _preview_index < 0
	$HUD/Pause.pressed.connect(_pause)
	_pause_menu.restart_requested.connect(func():
		load_level(_level)
		Transition.reveal())
	_pause_menu.menu_requested.connect(_open_menu)
	Motion.bind_presses($HUD)
	$World.add_child(_victory)
	$World.move_child(_victory, _effects.get_index())
	_victory.finished.connect(_show_result)
	_coach.step_changed.connect(_focus_coach)
	_coach.finished.connect(_on_first_encounter_answered.bind("basics", false))
	if _preview_index < 0:
		Feedback.start_music()
	_slot_rescue.text = "+1 slot  •  %d gold" % GAME_SETTINGS.slot_price
	if not level_file.is_empty():
		var custom := preload("res://src/core/level_json.gd").load_file(level_file)
		if custom.is_empty():
			push_error("Bölüm okunamadı: " + level_file)
		else:
			starting_level = custom
	load_level(starting_level)
	_content.get_node("Retry").pressed.connect(_continue_or_retry)
	_content.get_node("Menu").pressed.connect(_leave)
	# Atölye önizlemesinde dönülecek menü yok.
	_content.get_node("Menu").visible = _preview_index < 0


func _continue_or_retry() -> void:
	if campaign_number == 0 or session.outcome != LevelSessionModel.Outcome.Result.WIN:
		load_level(_level)
		return
	if not _save_win():
		return
	var next := campaign.playable()
	if next.is_empty():
		_open_menu()
		return
	campaign_number = campaign.current
	load_level(next)
	Transition.reveal()


func _open_menu() -> void:
	Transition.to_file("res://scenes/menu.tscn")


func _pause() -> void:
	# Biten bölümde sonuç kartı gelir, duraklatılacak oyun kalmaz.
	if session.outcome != LevelSessionModel.Outcome.Result.CONTINUE:
		return
	_pause_menu.open($HUD/Level.text)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _preview_index < 0:
		_handle_back()
		get_viewport().set_input_as_handled()


func _handle_back() -> void:
	if _purchase.visible:
		_purchase.hide()
	elif _pause_menu.visible:
		_pause_menu.close()
	elif _result.visible:
		_leave()
	elif session.outcome != LevelSessionModel.Outcome.Result.CONTINUE:
		_victory.skip()
	else:
		_pause()


func _leave() -> void:
	if campaign_number == 0 or not has_won() or _save_win():
		_open_menu()


## Kazanılan bölümü bir kez kaydeder. Yazma başarısızsa oyuncu yeniden deneyebilir.
func _save_win() -> bool:
	if campaign_number != campaign.current:
		return true
	var before := campaign.gold
	if not campaign.complete(campaign_number, _level.get("difficulty", 0)):
		_content.get_node("Details").text = "İlerleme kaydedilemedi. Tekrar dene."
		return false
	_earned = campaign.gold - before
	return true


func load_level(level: Dictionary) -> void:
	campaign.flush_time()
	_manual = false
	_free = false
	_purchase.hide()
	_update_speed_label()
	_level = level
	_delivered = 0
	_earned = 0
	_result.hide()
	_victory.reset()
	_effects.clear()
	_coach.stop()
	for layer in [$World/Cells, $World/Sources, $World/Slots, $World/Boxes, $World/Carriers]:
		for child in layer.get_children():
			child.free()
	level_name = str(level["name"])
	$HUD/Level.text = "Bölüm %d" % campaign_number if campaign_number > 0 else level_name
	session = LevelDataModel.create_session(level)
	_carrier_motion.clear()
	_cooldowns.clear()
	_flights.clear()
	_strikes.clear()
	_incoming.clear()
	_layout(size)
	if _teaches_basics():
		_coach.start()
	_take_strikes()
	_refresh_world()


func _exit_tree() -> void:
	if campaign:
		campaign.flush_time()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		_background = true
		if campaign:
			campaign.flush_time()
	if what in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN]:
		_background = false
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and _preview_index < 0:
		_handle_back()
	if what == NOTIFICATION_RESIZED and is_node_ready():
		_relayout()


func _relayout() -> void:
	_layout(size)
	_victory.place(_picture_rect())
	if _coach.visible:
		_focus_coach(_coach.step)
	if _result.visible:
		_place_result()
	_reposition_carriers()
	_refresh_world()
	_sync_carriers()


# Atölye önizlemesi bölümü jokersiz sınar ve oyuncunun gold'unu harcamaz.
func _can_offer_slot() -> bool:
	return _preview_index < 0 and session.can_add_slot(GAME_SETTINGS.max_slots)


func _offer_slot() -> void:
	if not _purchase.visible and _can_offer_slot():
		_purchase.open_slot(campaign, GAME_SETTINGS.slot_price, session.boxes.missing_slots())


func _add_slot() -> void:
	if session.add_slot(GAME_SETTINGS.max_slots):
		_relayout()


func _cycle_speed() -> void:
	if _preview_index >= 0:
		_preview_index = (_preview_index + 1) % PREVIEW_SPEEDS.size()
		_update_speed_label()
		return
	if _free or _purchase.visible or session.outcome != LevelSessionModel.Outcome.Result.CONTINUE:
		return
	if campaign.seconds <= 0:
		_purchase.open(campaign)
		return
	_manual = not _manual
	if not _manual:
		campaign.flush_time()
	_update_speed_label()


func _update_speed_label() -> void:
	if _preview_index >= 0:
		_speed.text = "▶▶ %d×" % PREVIEW_SPEEDS[_preview_index]
		return
	var left := ceili(campaign.seconds)
	var timer := "∞" if _free else "%02d:%02d" % [floori(left / 60.0), left % 60]
	_speed.text = "▶▶ %d×  %s" % [3 if _manual or _free else 1, timer]
	_speed.disabled = _free


func _process(delta: float) -> void:
	if _background or _purchase.visible or get_tree().paused:
		return
	var boost := delta if _free else 0.0
	if _manual and session.outcome == LevelSessionModel.Outcome.Result.CONTINUE:
		boost = minf(delta, campaign.seconds)
		var before := ceili(campaign.seconds)
		campaign.consume(boost)
		_manual = campaign.seconds > 0
		if before != ceili(campaign.seconds):
			_update_speed_label()
	# Aynı karede birden çok çıkış ve varış olabilsin. Editörün saati değişmez.
	var steps := 3 if boost > 0 else 1
	if _preview_index >= 0:
		steps = PREVIEW_SPEEDS[_preview_index]
		boost = delta
	for step in steps:
		if not is_in_motion() and _cooldowns.is_empty() and _carrier_motion.is_empty():
			break
		_advance_carriers(delta if step == 0 else boost)


func _advance_carriers(delta: float) -> void:
	var changed := false
	var delays := {}
	# Önceki kutu slota oturmadan arkasındaki çekiç vurmaya başlamaz.
	if not _strikes.is_empty() and _flights.is_empty():
		_advance_strikes(delta)
	for slot in _cooldowns.keys():
		delays[slot] = _cooldowns[slot]
		_cooldowns[slot] -= delta
		if _cooldowns[slot] <= 0:
			_cooldowns.erase(slot)
	for slot in _flights.keys():
		var flight: Dictionary = _flights[slot]
		delays[slot] = FLIGHT_SECONDS - flight.elapsed
		flight.elapsed = minf(FLIGHT_SECONDS, flight.elapsed + delta)
		_pose_flight(slot)
		if flight.elapsed >= FLIGHT_SECONDS:
			_flights.erase(slot)
			changed = true
			Feedback.play("land")
			_show_result()
	if not delays.is_empty():
		_refresh_links($World/Slots)
	if session.carriers.is_empty() and _carrier_motion.is_empty():
		return
	for carrier in session.carriers:
		var carrier_id: int = carrier["id"]
		if _carrier_motion.has(carrier_id):
			continue
		changed = true
		var exit_cell: Vector2i = session.exits[int(carrier["slot"])]
		var source: Vector2i = carrier["source"]
		var slot_rect: Rect2 = display_regions["slots"][int(carrier["slot"])]
		_carrier_motion[carrier_id] = {
			"position": slot_rect.get_center(),
			"segment_start": slot_rect.get_center(),
			"target": _board_cell_center(exit_cell),
			"stage": "exit",
			"from_anchor": "slot",
			"end_cell": exit_cell,
			"source_cell": source,
			"progress": 0.0,
			"slot": int(carrier["slot"]),
			"color": session.boxes.slots[int(carrier["slot"])]["color"],
			"loaded": false,
			"departed": false,
			"distance": 0.0,
			"route": [],
			"route_index": 0,
		}

	for carrier_id in _carrier_motion.keys():
		var motion: Dictionary = _carrier_motion[carrier_id]
		var remaining := delta
		if not motion.departed:
			if not _strikes.is_empty() or _flights.has(motion.slot) or _cooldowns.has(motion.slot) or not session.depart(carrier_id):
				continue
			_cooldowns[motion.slot] = GAME_SETTINGS.spawn_ms / 1000.0
			var count := $World/Slots.get_node_or_null("Slot_%d/Count" % motion.slot) as Label
			if count:
				_effects.bump(count, Vector2.ONE, 0.18)
			motion.route = GridPathsModel.route_to_source_neighbor(session.grid, motion.end_cell, motion.source_cell)
			motion.departed = true
			changed = true
			remaining = maxf(delta - float(delays.get(motion.slot, 0.0)), 0.0)
		while _carrier_motion.has(carrier_id):
			if motion["stage"] == "blocked":
				break
			var position: Vector2 = motion["position"]
			var target: Vector2 = motion["target"]
			var distance := position.distance_to(target)
			if distance <= 0.001:
				if not motion["loaded"]:
					if motion["stage"] == "exit":
						motion["route_index"] = 1
						var next_cell: Vector2i = motion["route"][1] if motion["route"].size() > 1 else motion["end_cell"]
						_set_motion_destination(motion, next_cell, "source")
					elif motion["route_index"] < motion["route"].size() - 1:
						motion["route_index"] += 1
						_set_motion_destination(motion, motion["route"][motion["route_index"]])
					elif session.collect_source(carrier_id):
						changed = true
						motion["loaded"] = true
						var source_cell: Vector2i = motion["source_cell"]
						var taken := $World/Sources.get_node_or_null("Source_%d_%d" % [source_cell.x, source_cell.y])
						if taken:
							taken.free()
						_effects.pop(motion.position, minf(24.0, _board_cell_rect(0).size.x), _presentation_color(motion.color))
						Feedback.play_collect()
						_take_refills()
						motion["route"] = GridPathsModel.route(session.grid, source_cell, session.pit, source_cell)
						if motion["route"].size() < 2:
							motion["stage"] = "blocked"
							continue
						_set_motion_destination(motion, source_cell, "source_cell")
					else:
						_carrier_motion.erase(carrier_id)
						break
				elif motion["stage"] == "source_cell":
					motion["route_index"] = 1
					_set_motion_destination(motion, motion["route"][1], "pit")
				elif motion["route_index"] < motion["route"].size() - 1:
					motion["route_index"] += 1
					_set_motion_destination(motion, motion["route"][motion["route_index"]])
				else:
					if session.deliver_to_pit(carrier_id):
						_delivered += 1
						changed = true
						var pit := $World/Cells/Pit as Sprite2D
						_effects.bump(pit, _fit(pit.texture, display_regions.transition), 0.14)
						Feedback.play("deliver")
					_carrier_motion.erase(carrier_id)
					break
				continue
			if remaining <= 0.0:
				break
			var travel_distance := remaining / CARRIER_STEP_SECONDS * 90.0
			var moved := minf(travel_distance, distance)
			motion.distance += moved
			var segment_distance: float = Vector2(motion["segment_start"]).distance_to(target)
			motion["progress"] = minf(float(motion["progress"]) + moved / maxf(segment_distance, 0.001), 1.0)
			motion["position"] = Vector2(motion["segment_start"]).lerp(target, float(motion["progress"]))
			remaining -= moved / 90.0 * CARRIER_STEP_SECONDS
	if changed:
		_refresh_boxes()
	_sync_carriers()


func _set_motion_destination(motion: Dictionary, cell: Vector2i, stage: String = "") -> void:
	motion["from_anchor"] = "cell"
	motion["from_cell"] = motion["end_cell"]
	motion["end_cell"] = cell
	motion["segment_start"] = motion["position"]
	motion["target"] = _board_cell_center(cell)
	motion["progress"] = 0.0
	if not stage.is_empty():
		motion["stage"] = stage


func _board_cell_center(coordinate: Vector2i) -> Vector2:
	if coordinate == session.pit:
		return display_regions.transition.get_center()
	return _board_cell_rect(coordinate.x, coordinate.y).get_center()


func _reposition_carriers() -> void:
	for motion in _carrier_motion.values():
		var start: Vector2 = display_regions["slots"][int(motion["slot"])].get_center() if motion["from_anchor"] == "slot" else _board_cell_center(motion["from_cell"])
		var target := _board_cell_center(motion["end_cell"])
		motion["segment_start"] = start
		motion["target"] = target
		motion["position"] = start.lerp(target, float(motion["progress"]))


func _board_cell_rect(column_index: int, row_index: int = 0) -> Rect2:
	var board: Rect2 = display_regions["board"]
	var columns := 0
	for row in session.grid:
		columns = maxi(columns, row.size())
	var rows := session.grid.size()
	var board_content_top := board.position.y + 12.0
	var board_content_height := maxf(board.end.y - board_content_top - 12.0, 1.0)
	var cell_size: float = minf((board.size.x - 24.0) / maxf(float(columns), 1.0), board_content_height / maxf(float(rows), 1.0))
	var left := board.position.x + (board.size.x - cell_size * columns) * 0.5
	var top := board_content_top + (board_content_height - cell_size * rows) * 0.5
	return Rect2(left + cell_size * column_index, top + cell_size * row_index, cell_size, cell_size)


func _input(event: InputEvent) -> void:
	var position := Vector2(-1.0, -1.0)
	if event is InputEventScreenTouch and event.pressed:
		position = event.position
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		position = event.position
	if position.x < 0.0:
		return
	if session.outcome != LevelSessionModel.Outcome.Result.CONTINUE:
		_victory.skip()
		return

	for column_index in range(session.boxes.columns.size()):
		var rect: Rect2 = display_regions["boxes"][column_index]
		if not rect.has_point(position):
			continue
		if not play_column(column_index):
			_refuse(column_index)
		return


func _refuse(column: int) -> void:
	var box := $World/Boxes.get_node_or_null("Box_%d_0" % column) as Node2D
	if not box or _purchase.visible or _background or get_tree().paused:
		return
	_effects.wiggle(box)
	Feedback.play("deny")
	Feedback.vibrate(35)


func play_column(column_index: int) -> bool:
	if _purchase.visible or _background or get_tree().paused:
		return false
	var before := session.boxes.columns.map(func(queue: Array) -> Array: return queue.duplicate())
	if not $World/Boxes.has_node("Box_%d_0" % column_index) or not session.select_column(column_index):
		return false
	Feedback.play("select")
	Feedback.vibrate(18)
	if _preview_index < 0 and not session.has_waiting_boxes():
		_free = true
		_manual = false
		campaign.flush_time()
		_update_speed_label()
	for old in session.boxes.moved:
		var dest: int = session.boxes.moved[old]
		var sprite := $World/Slots.get_node("Slot_%d" % old)
		sprite.name = "Slot_%d" % dest
		for state in [_flights, _cooldowns]:
			state.erase(dest)
			if state.has(old):
				state[dest] = state[old]
				state.erase(old)
	for motion in _carrier_motion.values():
		if not motion.departed and session.boxes.moved.has(motion.slot):
			motion.slot = session.boxes.moved[motion.slot]
	if not session.boxes.moved.is_empty():
		_reposition_carriers()
	for slot in session.boxes.entered:
		var col: int = session.boxes.entered[slot]
		var box := $World/Boxes.get_node("Box_%d_0" % col) as Sprite2D
		_flights[slot] = {"column": col, "elapsed": 0.0, "start": box.position, "gap": display_regions.stack_gap,
			"before": before[col]}
		box.reparent($World/Slots)
		box.name = "Slot_%d" % slot
		box.rotation = 0.0
	_take_strikes()
	_refresh_boxes()
	for col in session.boxes.entered.values():
		_open_package(col, before[col])
	_coach.box_selected()
	_advance_carriers(0.0)
	return true


## Paketten çıkan kutu paketin altından öne kayar. Boşalan paket yerinde açılıp kaybolur.
func _open_package(column: int, before: Array) -> void:
	var front := $World/Boxes.get_node_or_null("Box_%d_0" % column)
	if not front or before.size() < 2 or not _present_box(before[1], 1).get("hidden", false):
		return
	$World/Boxes.move_child(front, 0)
	if _box_presentation(column, 1).get("hidden", false) or display_regions.box_stacks[column].size() < 2:
		return
	var rect: Rect2 = display_regions.box_stacks[column][1]
	_effects.pop(rect.get_center(), minf(rect.size.x, rect.size.y) * WAITING_SCALE, Color.WHITE, HIDDEN_BOX)


func can_play_column(column: int) -> bool:
	return not session.boxes.selection(column).is_empty()


func has_won() -> bool:
	return session.outcome == LevelSessionModel.Outcome.Result.WIN


func is_in_motion() -> bool:
	return not _flights.is_empty() or not _strikes.is_empty() or not session.carriers.is_empty()


func _take_strikes() -> void:
	for event in session.strikes:
		var wait := 0.0
		if not _strikes.is_empty():
			wait = maxf(0.0, STRIKE_GAP - float(_strikes.back().elapsed))
		event.elapsed = -wait
		_strikes.append(event)
	session.strikes.clear()


func _advance_strikes(delta: float) -> void:
	var landed := false
	for event in _strikes.duplicate():
		event.elapsed += delta
		if event.elapsed >= STRIKE_SECONDS:
			if event.has("sprite"):
				event.sprite.free()
			_strikes.erase(event)
			_land_strike(event)
			landed = true
		elif event.elapsed >= 0:
			_pose_strike(event)
	if _strikes.is_empty():
		_refresh_world()
	elif landed:
		_refresh_boards()


func _land_strike(event: Dictionary) -> void:
	var broken: bool = event.left == 0 and not event.board.is_empty()
	Feedback.play("break" if broken else "strike")
	Feedback.vibrate(45 if broken else 25)
	if broken:
		_effects.shake($World)
		for cell in event.board.cells:
			_effects.burst(_board_cell_center(cell), WOOD_BITS, maxi(3, 24 / event.board.cells.size()))


func _take_refills() -> void:
	if not session.refills.is_empty():
		Feedback.play("refill")
	for event in session.refills:
		var cell: Vector2i = event.cell
		_incoming[cell] = _incoming.get(cell, 0) + 1
		var side := minf(24.0, _board_cell_rect(cell.x, cell.y).size.x)
		var from := _board_cell_center(event.from)
		var cargo := Sprite2D.new()
		cargo.texture = CUBE
		cargo.self_modulate = _presentation_color(event.color)
		cargo.scale = Vector2.ONE * side / CUBE.get_width()
		cargo.position = from
		cargo.z_index = 5
		$World/Sources.add_child(cargo)
		var target := _board_cell_center(cell)
		var tween := cargo.create_tween()
		tween.tween_method(func(t: float): cargo.position = from.lerp(target, t) + Vector2.UP * sin(PI * t) * 18,
			0.0, 1.0, REFILL_SECONDS)
		tween.tween_callback(func():
			_incoming[cell] -= 1
			if _incoming[cell] <= 0:
				_incoming.erase(cell)
			cargo.queue_free()
			_refresh_sources()
			_show_result())
		if event.left == 0:
			var view := $World/Sources.get_node_or_null("Machine_%d" % event.id)
			if view:
				view.name = "Spent"
				view.left = 0
				view.area.clear()
				view.queue_redraw()
				var fade: Tween = view.create_tween()
				fade.tween_property(view, "scale", Vector2.ZERO, REFILL_SECONDS)
				fade.tween_callback(view.queue_free)
	if not session.refills.is_empty():
		_refresh_machines()
	session.refills.clear()


func _refresh_machines() -> void:
	for id in session.machines:
		var machine: Dictionary = session.machines[id]
		var view := $World/Sources.get_node_or_null("Machine_%d" % id) as MachineView
		if not view:
			view = MachineView.new(id)
			$World/Sources.add_child(view)
		var area: Array[Rect2] = []
		for cell in machine.area:
			area.append(_board_cell_rect(cell.x, cell.y))
		view.present(_board_cell_rect(machine.cell.x, machine.cell.y), _presentation_color(machine.color), machine.left, area)


func _pose_strike(event: Dictionary) -> void:
	var from: Rect2 = display_regions.boxes[event.column]
	if not event.has("sprite"):
		event.sprite = Sprite2D.new()
		event.sprite.texture = HAMMER
		event.sprite.z_index = 7
		$World/Boxes.add_child(event.sprite)
	var sprite: Sprite2D = event.sprite
	var view := $World/Sources.get_node_or_null("Board_%d" % event.target) as BoardView
	var target := view.center() if view else from.get_center() + Vector2.UP * 60
	var t: float = event.elapsed / STRIKE_SECONDS
	var travel := smoothstep(0.0, 0.7, t)
	sprite.position = from.get_center().lerp(target, travel)
	sprite.rotation = lerpf(0.0, -0.9, travel) + 1.6 * smoothstep(0.75, 1.0, t)
	sprite.scale = Vector2.ONE * minf(from.size.x, from.size.y) * 0.9 / HAMMER.get_width()
	sprite.modulate.a = 1.0 if view else 1.0 - t


# Sıradaki vuruş ekrana ulaşana kadar tahta önceki canıyla görünür.
func _refresh_boards() -> void:
	var shown := {}
	for id in session.boards:
		shown[id] = [session.boards[id], session.boards[id].hp]
	for i in range(_strikes.size() - 1, -1, -1):
		if not _strikes[i].board.is_empty():
			shown[_strikes[i].target] = [_strikes[i].board, _strikes[i].left + 1]
	for child in $World/Sources.get_children():
		if child is BoardView and not shown.has(child.number):
			child.free()
	for id in shown:
		var view := $World/Sources.get_node_or_null("Board_%d" % id) as BoardView
		if not view:
			view = BoardView.new(id)
			$World/Sources.add_child(view)
		var board: Dictionary = shown[id][0]
		var rects: Array[Rect2] = []
		for cell in board.cells:
			rects.append(_board_cell_rect(cell.x, cell.y))
		view.present(rects, shown[id][1], board.max)


func _layout(view_size: Vector2) -> void:
	var margin := view_size.x * 0.035
	var width := view_size.x - margin * 2.0
	var board_y := 58.0
	var transition_h := 28.0
	var slot_h := clampf(view_size.y * 0.08, 52.0, 62.0)
	var bottom_h := 68.0
	var gap := 8.0
	var box_gap_y := minf(4.0, view_size.y * 0.04 / maxf(1, _level.get("visible", 1)))
	var max_column_depth := 1
	for column in session.boxes.columns:
		max_column_depth = maxi(max_column_depth, column.size())
	max_column_depth = mini(max_column_depth, _level.get("visible", max_column_depth))
	var stack_gaps := maxi(max_column_depth - 1, 0) * box_gap_y
	# Tahtaya ekranın %40'ını ayır, üç sırada dokunma alanını en az 48 tut.
	var stack_budget := view_size.y * 0.60 - board_y - transition_h - slot_h - bottom_h - 4 * gap
	var box_h := clampf((stack_budget - stack_gaps) / max_column_depth, 48.0, 70.0)
	box_h = minf(box_h, view_size.y * 0.29 / max_column_depth)
	var stack_height := max_column_depth * box_h + stack_gaps
	var boxes_y := view_size.y - bottom_h - gap - stack_height
	var slots_y := boxes_y - gap - slot_h
	var board_h := maxf(72.0, slots_y - board_y - transition_h - 2 * gap)
	var transition_y := board_y + board_h + gap
	var slot_rects: Array[Rect2] = []
	var slot_gap := minf(8.0, width * 0.16 / maxi(1, session.boxes.slots.size()))
	var slot_width := minf(68.0, (width - slot_gap * maxi(session.boxes.slots.size() - 1, 0)) / maxf(float(session.boxes.slots.size()), 1.0))
	var slot_left := (view_size.x + slot_gap - (slot_width + slot_gap) * session.boxes.slots.size()) / 2.0
	for slot_index in range(session.boxes.slots.size()):
		slot_rects.append(Rect2(slot_left + slot_index * (slot_width + slot_gap), slots_y, slot_width, slot_h))
	var box_rects: Array[Rect2] = []
	var box_stacks: Array[Array] = []
	var box_gap := minf(10.0, width * 0.18 / maxi(1, session.boxes.columns.size()))
	var box_width := minf(box_h, (width - box_gap * maxi(session.boxes.columns.size() - 1, 0)) / maxf(float(session.boxes.columns.size()), 1.0))
	var box_left := (view_size.x + box_gap - (box_width + box_gap) * session.boxes.columns.size()) / 2.0
	for column_index in range(session.boxes.columns.size()):
		var top_rect := Rect2(box_left + column_index * (box_width + box_gap), boxes_y, box_width, box_h)
		box_rects.append(top_rect)
		var stack_rects: Array[Rect2] = []
		for box_index in range(max_column_depth):
			stack_rects.append(Rect2(top_rect.position + Vector2(0.0, box_index * (box_h + box_gap_y)), top_rect.size))
		box_stacks.append(stack_rects)
	display_regions = {
		"board": Rect2(margin, board_y, width, board_h),
		"transition": Rect2(margin, transition_y, width, transition_h),
		"slots": slot_rects,
		"boxes": box_rects,
		"box_stacks": box_stacks, "stack_gap": Vector2.DOWN * (box_h + box_gap_y),
		"bottom_strip": Rect2(margin, view_size.y - bottom_h, width, bottom_h),
	}


# Sonuç, çekiç ve generatör canlandırmaları bitince görünür. Galibiyette önce resim kutlanır.
func _show_result() -> void:
	if not _flights.is_empty() or not _strikes.is_empty() or not _incoming.is_empty() or _outcome_message().is_empty():
		_result.hide()
		return
	if _result.visible or _victory.playing:
		return
	if _coach.visible:
		_coach.stop()
	if has_won() and not _victory.done:
		_victory.play(_picture(), _picture_rect(), display_regions.transition.get_center(), _effects)
		return
	_present_result()


func _present_result() -> void:
	var won := has_won()
	_content.get_node("Title").text = _outcome_message()
	_content.get_node("Details").text = _result_details(won)
	_content.get_node("Reward").visible = _earned > 0
	_content.get_node("Reward/Amount").text = "+%d" % _earned
	_result.color.a = 0.12 if won else 0.45
	_result.show()
	_place_result()
	var card := _result.get_node("Card") as Control
	_result.create_tween().tween_property(_result, "modulate:a", 1.0, 0.15).from(0.0)
	card.create_tween().tween_property(card, "scale", Vector2.ONE, 0.35) \
		.from(Vector2.ONE * 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not won:
		_effects.shake($World)
		Feedback.duck_music(1.2)
		Feedback.play("lose")
		Feedback.vibrate(180)
	elif _earned > 0:
		var amount: Label = _content.get_node("Reward/Amount")
		var tween := amount.create_tween()
		tween.tween_interval(0.25)
		tween.tween_callback(Feedback.play.bind("coin"))
		tween.tween_method(func(gold: float): amount.text = "+%d" % roundi(gold), 0.0, float(_earned), 0.5)


func _result_details(won: bool) -> String:
	var title := "Bölüm %d" % campaign_number if campaign_number > 0 else level_name
	if won:
		return "%s tamamlandı" % title + ("\nBakiye  %d gold" % campaign.gold if _earned > 0 else "")
	var total := _delivered + session.remaining()
	return "%s\nResmin %%%d kadarı toplandı" % [title, floori(100.0 * _delivered / maxi(1, total))]


## Kart tahtanın altında durur. Böylece resim veya kilitlenen tahta görünür kalır.
func _place_result() -> void:
	var card := _result.get_node("Card") as Control
	card.reset_size()
	var top: float = display_regions.board.end.y + 12.0
	card.position = Vector2((size.x - card.size.x) / 2, clampf(top, 0.0, maxf(0.0, size.y - card.size.y - 12.0)))
	card.pivot_offset = card.size / 2


## Bölümün ilk hâlindeki hücre renkleri.
func _picture() -> Array:
	return _level.grid.map(func(row: Array) -> Array:
		return row.map(func(cell: Variant) -> Color:
			return _presentation_color(cell.color) if cell is Dictionary else Color.TRANSPARENT))


func _picture_rect() -> Rect2:
	var first := _board_cell_rect(0, 0)
	return Rect2(first.position, first.size * Vector2(_level.grid[0].size(), _level.grid.size()))


func _outcome_message() -> String:
	if session.outcome == LevelSessionModel.Outcome.Result.WIN:
		return "Kazandın"
	if session.outcome == LevelSessionModel.Outcome.Result.LOSS:
		return "Kilitlendin"
	return ""


func _outcome_message_width() -> float:
	var message := _outcome_message()
	if message.is_empty():
		return 0.0
	var font_size := clampi(int(size.x * 0.07), 20, 26)
	return ThemeDB.fallback_font.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x


func _box_presentation(column_index: int, box_index: int = 0) -> Dictionary:
	if column_index < 0 or column_index >= session.boxes.columns.size() or box_index < 0 or box_index >= session.boxes.columns[column_index].size():
		return {"color": "", "label": "", "remaining": 0}
	return _present_box(session.boxes.columns[column_index][box_index], box_index)


func _present_box(box: Dictionary, box_index: int) -> Dictionary:
	if box.get("special_type") == "hammer":
		return {"color": "hammer", "label": "Çekiç", "remaining": "#%d" % box.target, "special_type": "hammer", "target": box.target}
	if box.get("special_type") == "hidden_stack":
		var count := "×%d" % box.contents.size() if box.show_count else ""
		return {"color": "?", "label": "?", "remaining": count, "special_type": "hidden_stack", "hidden": true}
	if box.get("special_type", "") == "hidden_box" and box_index > 0:
		return {"color": "?", "label": "?", "remaining": "?", "special_type": "hidden_box", "hidden": true}
	var color: String = box.get("color", "red")
	var data := {"color": color, "label": _color_label(color), "remaining": int(box.get("remaining", 0))}
	if box.has("special_type") and box.special_type != "hidden_box":
		data.special_type = box.special_type
		if box.has("key"):
			data.key = box.key
		if box.has("pair_id"):
			data.pair_id = box.pair_id
	return data


## Kampanyanın ilk bölümünde veya alıştırmada, daha önce görülmediyse.
func _teaches_basics() -> bool:
	return _preview_index < 0 and not EncounterRecords.has_seen(_encounter_records, "basics") \
		and (campaign_number == 1 or _level == LevelDataModel.PLAYABLE_EXAMPLE)


func _focus_coach(step: int) -> void:
	var area := Rect2()
	if step == 0:
		area = display_regions.boxes[_suggested_column()]
	elif step == 2:
		area = display_regions.slots[0].merge(display_regions.slots[-1])
	_coach.focus(area, display_regions.board.position.y + 10.0)


## Kutusunun en büyük bölümünü hemen toplayabilecek sütun.
func _suggested_column() -> int:
	var open := session.available_counts()
	var best := 0
	var best_share := -1.0
	for column in session.boxes.columns.size():
		if not can_play_column(column):
			continue
		var box: Dictionary = session.boxes.columns[column][0]
		var share := minf(1.0, float(open.get(box.color, 0)) / box.remaining)
		if share > best_share:
			best = column
			best_share = share
	return best


func _check_first_encounter() -> void:
	var encounter := $FirstEncounter
	if encounter.visible or _coach.visible:
		return
	var visible_boxes: Array = []
	if not session.locked.is_empty() or not session.unlocked.is_empty():
		visible_boxes.append({"special_type": "lock_box"})
	if not session.boards.is_empty() or not _strikes.is_empty():
		visible_boxes.append({"special_type": "board"})
	if not session.machines.is_empty():
		visible_boxes.append({"special_type": "machine"})
	for slot in session.boxes.slots:
		if slot is Dictionary:
			visible_boxes.append(slot)
	for ci in mini(session.boxes.columns.size(), display_regions.box_stacks.size()):
		var visible_count: int = display_regions.box_stacks[ci].size()
		for bi in mini(visible_count, session.boxes.columns[ci].size()):
			visible_boxes.append(session.boxes.columns[ci][bi])
	for box in visible_boxes:
		var kind := str(box.get("special_type", ""))
		if kind == "hammer":
			kind = "board"
		if kind.is_empty() or EncounterRecords.has_seen(_encounter_records, kind):
			continue
		encounter.present(kind, _preview_index >= 0)
		return


func _on_first_encounter_answered(kind: String, workshop: bool) -> void:
	_encounter_records[kind] = true
	if not workshop and not EncounterRecords.save_file(encounter_records_path, _encounter_records):
		push_warning("Özel blok onayı kaydedilemedi.")
	_check_first_encounter()


func _load_encounter_records() -> void:
	_encounter_records = EncounterRecords.load_file(encounter_records_path)


func _slot_presentation(slot_index: int = 0) -> Dictionary:
	if slot_index < 0 or slot_index >= session.boxes.slots.size():
		return {"occupied": false, "color": "", "label": "", "remaining": 0}
	var box: Variant = session.boxes.slots[slot_index]
	if box is Dictionary:
		var color := str(box.get("color", ""))
		var remaining := int(box.get("remaining", 0))
		var data := {"occupied": true, "color": color, "label": _color_label(color), "remaining": remaining}
		if box.has("pair_id"):
			data.pair_id = box.pair_id
		return data
	return {"occupied": false, "color": "", "label": "", "remaining": 0}


func _presentation_color(color: String) -> Color:
	if color == "hammer":
		return Color.WHITE
	if _level.has("palette"):
		return Color(_level.palette[int(color)])
	return BOX_COLORS.get(color, MUTED)


func _color_label(color: String) -> String:
	return {"red": "KIRMIZI", "blue": "MAVİ"}.get(color, color.to_upper())


func _sprite(layer: Node, key: String, texture: Texture2D, rect: Rect2, tint := Color.WHITE) -> Sprite2D:
	var sprite := layer.get_node_or_null(key) as Sprite2D
	if not sprite:
		sprite = Sprite2D.new()
		sprite.name = key
		layer.add_child(sprite)
	sprite.texture = texture
	sprite.self_modulate = tint
	sprite.position = rect.get_center()
	sprite.scale = _fit(texture, rect)
	return sprite


func _fit(texture: Texture2D, rect: Rect2) -> Vector2:
	return Vector2.ONE * minf(rect.size.x, rect.size.y) / texture.get_width()


func _refresh_world() -> void:
	var board: Rect2 = display_regions.board
	$World/Tray.position = board.position
	$World/Tray.size = board.size
	_sprite($World/Cells, "Pit", PIT, display_regions.transition)
	_refresh_sources()
	_refresh_machines()
	_refresh_boards()
	_refresh_boxes()


func _refresh_sources() -> void:
	for y in session.grid.size():
		for x in session.grid[y].size():
			var cell := _board_cell_rect(x, y)
			var key := "%d_%d" % [x, y]
			var value: Variant = session.grid[y][x]
			if _incoming.has(Vector2i(x, y)):
				value = null
			if value is Dictionary and _level.has("palette"):
				var tile := $World/Sources.get_node_or_null("Source_" + key) as ColorRect
				if not tile:
					tile = ColorRect.new()
					tile.use_parent_material = true
					tile.name = "Source_" + key
					tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
					$World/Sources.add_child(tile)
				# Bitişik hücrelerin ortak kenarını aynı piksele yuvarla.
				tile.position = cell.position.round()
				tile.size = cell.end.round() - tile.position
				tile.color = _presentation_color(value.color)
			elif value is Dictionary:
				var side := minf(24.0, cell.size.x)
				var rect := Rect2(cell.get_center() - Vector2.ONE * side / 2, Vector2.ONE * side)
				_sprite($World/Sources, "Source_" + key, CUBE, rect, _presentation_color(value.color))
			elif $World/Sources.has_node("Source_" + key):
				$World/Sources.get_node("Source_" + key).free()


func _refresh_links(layer: Node) -> void:
	var first := {}
	for sprite in layer.get_children():
		var id: String = sprite.get_meta("pair_id", "")
		var link := sprite.get_node_or_null("Link") as Line2D
		if link:
			link.hide()
		if id.is_empty():
			continue
		if not first.has(id):
			first[id] = sprite
			continue
		if not link:
			link = Line2D.new()
			link.name = "Link"
			link.default_color = Color("ffda70")
			link.begin_cap_mode = Line2D.LINE_CAP_ROUND
			link.end_cap_mode = Line2D.LINE_CAP_ROUND
			link.z_index = 1
			sprite.add_child(link)
		var delta: Vector2 = sprite.to_local(first[id].global_position)
		var inset := delta.normalized() * minf(sprite.texture.get_width() * 0.34, delta.length() * 0.35)
		link.width = sprite.texture.get_width() * 0.1
		link.points = PackedVector2Array([inset, delta - inset])
		link.show()


func _refresh_boxes() -> void:
	for i in session.boxes.slots.size():
		var rect: Rect2 = display_regions.slots[i]
		_sprite($World/Slots, "Base_%d" % i, CUBE, rect, Color("fff9ee"))
		_show_box($World/Slots, "Slot_%d" % i, rect.grow(-minf(4.0, rect.size.x * 0.1)), _slot_presentation(i))
	for i in session.boxes.columns.size():
		for j in display_regions.box_stacks[i].size():
			_show_box($World/Boxes, "Box_%d_%d" % [i, j], display_regions.box_stacks[i][j], _box_presentation(i, j), j > 0)

	var message := _outcome_message()
	for slot in _flights:
		_pose_flight(slot)
	_refresh_links($World/Boxes)
	_refresh_links($World/Slots)
	_slot_rescue.visible = session.outcome == LevelSessionModel.Outcome.Result.LOSS and _can_offer_slot()
	_check_first_encounter()
	_refresh_keys()
	if not message.is_empty():
		campaign.flush_time()
		if campaign_number > 0:
			var won := session.outcome == LevelSessionModel.Outcome.Result.WIN
			_content.get_node("Retry").text = "Devam et" if won else "Tekrar dene"
			if won:
				_save_win()
	_show_result()


func _show_box(layer: Node, key: String, rect: Rect2, data: Dictionary, waiting := false) -> void:
	if data.color.is_empty():
		var gone := layer.get_node_or_null(key) as Sprite2D
		if gone:
			if layer == $World/Slots:
				_effects.pop(gone.position, minf(rect.size.x, rect.size.y), gone.self_modulate)
				Feedback.play("clear")
			gone.free()
		return
	var hammer: bool = data.get("special_type") == "hammer"
	var box := _sprite(layer, key, HAMMER if hammer else (HIDDEN_BOX if data.get("hidden", false) else CUBE), rect, Color.WHITE if data.get("hidden", false) else _presentation_color(data.color))
	box.modulate.a = 1.0
	if waiting:
		box.scale *= WAITING_SCALE
	var count := box.get_node_or_null("Count") as Label
	if not count:
		count = Label.new()
		count.name = "Count"
		count.size = CUBE.get_size()
		count.position = -count.size / 2.0 - Vector2(0, 12)
		count.pivot_offset = count.size / 2.0
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		count.add_theme_font_size_override("font_size", 82)
		count.add_theme_constant_override("outline_size", 14)
		count.add_theme_color_override("font_outline_color", Color("462a41"))
		box.add_child(count)
	count.text = str(data.remaining)
	# Slottaki sayı arıların üstünde, uçan kutunun altında çizilir.
	count.z_index = 1 if layer == $World/Slots else 0
	# Çekiç, hedef tahtanın numarasını ve rengini taşır.
	count.self_modulate = BoardView.tint(data.target) if hammer else Color.WHITE
	count.visible = not data.get("hidden", false) or data.get("special_type") == "hidden_stack" and data.remaining != ""
	var special := box.get_node_or_null("SpecialType") as Label
	if not special:
		special = Label.new()
		special.name = "SpecialType"
		special.size = Vector2(CUBE.get_width(), 28)
		special.position = Vector2(-special.size.x / 2.0, -CUBE.get_width() / 2.0 - 28)
		special.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		special.add_theme_font_size_override("font_size", 18)
		special.add_theme_color_override("font_color", Color("fff4a6"))
		special.add_theme_color_override("font_outline_color", Color("462a41"))
		special.add_theme_constant_override("outline_size", 4)
		box.add_child(special)
	box.set_meta("pair_id", data.get("pair_id", ""))
	var lock := box.get_node_or_null("Lock")
	if lock and (not data.has("key") or lock.number != int(data.key.id)):
		lock.free()
		lock = null
	if data.has("key") and not lock:
		lock = KeyBadge.new(int(data.key.id), true)
		lock.name = "Lock"
		lock.scale = Vector2.ONE * CUBE.get_width() / 48.0
		box.add_child(lock)
	if lock:
		count.hide()
	special.visible = not lock and not hammer and data.get("pair_id") == null and not data.get("hidden", false) and not str(data.get("special_type", "")).is_empty()
	special.text = "Gizli Kutu" if data.get("hidden", false) else str(data.get("special_type", "")).replace("_", " ").capitalize()


func _key_marker(id: int, cell: Vector2i) -> Node2D:
	var name_id := "Key_%d" % id
	var marker := $World/Sources.get_node_or_null(name_id) as Node2D
	if not marker:
		marker = KeyBadge.new(id, false)
		marker.name = name_id
		$World/Sources.add_child(marker)
	marker.position = _board_cell_center(cell)
	marker.scale = Vector2.ONE * clampf(_board_cell_rect(cell.x, cell.y).size.x / 42.0, 0.55, 1.2)
	return marker


func _refresh_keys() -> void:
	# Yolu açan vuruş görünmeden anahtar uçmasın.
	if not _strikes.is_empty():
		return
	for box in session.locked:
		if session.grid[box.key.y][box.key.x] is String:
			continue
		_key_marker(int(box.key.id), Vector2i(box.key.x, box.key.y))
	for event in session.unlocked:
		Feedback.play("unlock")
		var marker: Node2D = _key_marker(int(event.id), event.cell)
		var stack: Array = display_regions.box_stacks[event.column]
		var target: Vector2 = stack[mini(event.row, stack.size() - 1)].get_center()
		var lock := KeyBadge.new(int(event.id), true)
		lock.position = target
		lock.scale = marker.scale
		$World/Boxes.add_child(lock)
		var tween := marker.create_tween()
		tween.tween_property(marker, "position", target, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_callback(func():
			_effects.burst(target, [BoardView.tint(int(event.id)), Color("ffdf71")], 10)
			lock.queue_free())
		tween.tween_property(marker, "scale", Vector2.ZERO, 0.12)
		tween.tween_callback(marker.queue_free)
	session.unlocked.clear()


func _sync_carriers() -> void:
	for unit in $World/Carriers.get_children():
		if not _carrier_motion.has(unit.get_meta("carrier_id")):
			unit.free()
	for id in _carrier_motion:
		var motion: Dictionary = _carrier_motion[id]
		if not motion.departed:
			continue
		var key := "Carrier_%d" % id
		var unit := $World/Carriers.get_node_or_null(key) as Bee
		if not unit:
			unit = Bee.new()
			unit.name = key
			unit.set_meta("carrier_id", id)
			$World/Carriers.add_child(unit)
		unit.position = motion.position
		var color := _presentation_color(motion.color)
		unit.set_meta("stage", motion.stage)
		if motion.loaded and not unit.has_node("Cargo"):
			var cargo := _sprite(unit, "Cargo", CUBE, Rect2(-17, -2, 11, 11), color)
			cargo.show_behind_parent = true
			cargo.rotation = -0.18
		unit.pose(motion.target - motion.position, motion.distance, color)


func _pose_flight(slot: int) -> void:
	var flight: Dictionary = _flights[slot]
	var column: int = flight.column
	var t: float = flight.elapsed / FLIGHT_SECONDS
	var progress := smoothstep(0.0, 0.86, t)
	var arc := sin(PI * progress)
	var squash := sin(PI * smoothstep(0.78, 1.0, t)) * 0.12
	var box := $World/Slots.get_node("Slot_%d" % slot) as Sprite2D
	var target: Rect2 = display_regions.slots[slot].grow(-minf(4.0, display_regions.slots[slot].size.x * 0.1))
	var start: Rect2 = display_regions.boxes[column]
	box.position = Vector2(flight.start).lerp(target.get_center(), progress) + Vector2.UP * arc * 33
	box.rotation = arc * clampf((target.get_center().x - start.get_center().x) / 230, -0.3, 0.3)
	var width := lerpf(start.size.x, minf(target.size.x, target.size.y), progress)
	box.scale = Vector2(1 + squash, 1 - squash) * width * (1 + arc * 0.15) / CUBE.get_width()
	box.z_index = 2 if t < 1 else 0
	var stack: Array = display_regions.box_stacks[column]
	var queue: Array = session.boxes.columns[column]
	var before: Array = flight.before
	for row in mini(stack.size(), queue.size()):
		# Yığın yerinde kalınca arkasındaki kutular da kaymaz.
		if row > 0 and row < before.size() and is_same(queue[row], before[row]):
			continue
		var next := $World/Boxes.get_node("Box_%d_%d" % [column, row]) as Sprite2D
		if _box_presentation(column, row).get("hidden", false):
			# Gizli paket kaymaz. Yeni yerinde belirir, orada zaten paket varsa kıpırdamaz.
			if row >= before.size() or not _present_box(before[row], row).get("hidden", false):
				next.modulate.a = progress
			continue
		if row == 0:
			next.scale = _fit(next.texture, stack[0]) * lerpf(WAITING_SCALE, 1.0, progress)
		elif row == stack.size() - 1:
			next.modulate.a = progress
			continue
		next.position = stack[row].get_center() + flight.gap * (1.0 - progress)
