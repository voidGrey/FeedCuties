extends GutTest

const State := preload("res://src/core/luck/luck_state.gd")
const Spin := preload("res://src/core/luck/luck_spin.gd")
const Items := preload("res://src/core/luck/luck_items.gd")
const LevelXp := preload("res://src/core/luck/level_xp.gd")
const NONE := {"slot": 0, "pick": 0, "bomb": 0, "color": 0}

var rng: RandomNumberGenerator


func before_each() -> void:
	rng = RandomNumberGenerator.new()
	rng.seed = 7


func _score(shown: Array, parts := [], golden := [], growth := 0) -> Dictionary:
	var shiny := golden.duplicate()
	while shiny.size() < shown.size():
		shiny.append(false)
	return Spin.score(shown, shiny, parts, growth)


func test_pictures_pay_and_boost_their_neighbours() -> void:
	assert_eq(_score(["strawberry", "cookie", "coin"]).honey, 6)
	assert_eq(_score(["strawberry", "cookie", "coin"]).gold, 5)
	assert_eq(_score(["cookie", "flower", "cookie"]).honey, 17)
	assert_eq(_score(["cookie", "coin", "flower"]).honey, 5, "Çiçek yalnızca yanındakini etkiler")
	assert_eq(_score(["flower", "coin", "cookie"], ["ring"]).honey, 9, "Halka uçları komşu yapar")
	assert_eq(_score(["mushroom", "coin", "mushroom"]).honey, 14)
	assert_eq(_score(["mushroom", "coin", "bomb"]).honey, 2)
	assert_eq(_score(["seed", "coin", "bomb"], [], [], 6).honey, 7)
	assert_eq(_score(["honeycomb", "coin", "bomb"]).honey, 6)


func test_golden_star_and_twin_multiply() -> void:
	assert_eq(_score(["cookie", "coin", "bomb"], [], [true]).honey, 12)
	var star := _score(["cookie", "star", "coin"])
	assert_eq(star.honey, 13)
	assert_eq(star.gold, 15)
	assert_eq(_score(["bomb", "cookie", "coin"], ["twin"]).honey, 8)


func test_rainbow_copies_its_left_neighbour_or_the_right_one() -> void:
	assert_eq(_score(["bomb", "rainbow", "coin"]).jokers, ["bomb"])
	assert_eq(_score(["rainbow", "rainbow", "pick"]).jokers, ["pick", "pick"])
	assert_eq(_score(["rainbow", "rainbow", "rainbow"]).honey, 12)


func test_jokers_need_a_pair_or_gold() -> void:
	assert_eq(_score(["bomb", "coin", "pick"]).jokers, [])
	assert_eq(_score(["bomb", "coin", "bomb"]).jokers, ["bomb"])
	assert_eq(_score(["bomb", "bomb", "bomb"]).jokers, ["bomb", "bomb"])
	assert_eq(_score(["coin", "slot", "coin"], [], [false, true]).jokers, ["slot", "slot"], "Altın joker tek başına 2 joker verir")
	assert_eq(_score(["bomb", "slot", "bomb"], [], [true]).jokers.size(), 3)


func test_parts_add_notes() -> void:
	assert_eq(_score(["coin", "bomb", "bomb"], ["gear"]).honey, 6)
	assert_eq(_score(["bomb", "coin", "bomb"], ["gear", "ring"]).honey, 6)
	assert_eq(_score(["coin", "bomb", "slot"], ["funnel"]).honey, 4)
	assert_eq(_score(["cookie", "cookie", "slot"], ["funnel"]).honey, 8)


func test_combos_ignore_order_and_are_all_reachable() -> void:
	assert_eq(_score(["flower", "strawberry", "cookie"]).combo, "picnic")
	assert_eq(_score(["cookie", "bomb", "strawberry"]).combo, "")
	for id in Items.COMBOS:
		assert_eq(Items.combo_of(Items.COMBOS[id].of), id)
	for id in Items.UNLOCKS:
		assert_true(Items.PICTURES.has(id) or Items.PARTS.has(id), id)
	assert_false("star" in Items.unlocked(Items.PICTURES.keys(), 0))
	assert_true("star" in Items.unlocked(Items.PICTURES.keys(), Items.UNLOCKS.size()))


## Bütün seçimleri ve çevirmeleri bitirir, sandığı döndürür.
func _finish_work(state: Dictionary) -> Dictionary:
	var chest := {}
	for i in 200:
		var job := State.next(state)
		if job.is_empty():
			return chest
		if job == "spin":
			var result := State.spin(state, NONE, [], rng)
			chest = result.get("chest", chest)
		else:
			assert_true(State.choose(state, 0, rng), job)
	fail_test("İşler bitmedi")
	return chest


func test_tour_offers_choices_then_resets_only_the_machine() -> void:
	var state := State.start()
	for level in range(1, 6):
		State.win(state, 0, 0, rng)
		assert_eq(state.step, level)
		assert_eq(state.picks, [["picture"], ["picture", "part"], ["picture"], ["picture", "part"], []][level - 1])
		assert_eq(State.next(state), "spin", "Önce çevrilir, sonra resim seçilir")
		if level == 5:
			assert_eq(state.bag.count("strawberry") <= 3, true)
			assert_eq(state.parts.size(), 2)
			state.upgrades.shine = 1
			state.level = 4
		var chest := _finish_work(state)
		assert_eq(chest.is_empty(), level < 5)
	assert_eq(state.step, 0)
	assert_eq(state.bag, Items.START_BAG)
	assert_eq(state.parts, [])
	assert_eq(state.honey, 0)
	assert_eq(state.tours, 1)
	assert_eq(state.level, 4)
	assert_eq(state.upgrades, {"shine": 1})


func test_full_jar_raises_the_goal_and_gives_a_prize_at_least_every_second_time() -> void:
	var state := State.start()
	var looks := 0
	for i in 6:
		state.step = State.TOUR
		state.spins = 1
		state.honey = 9999
		var chest: Dictionary = State.spin(state, NONE, ["queen"], rng).chest
		assert_true(chest.full)
		looks += 1 if chest.look == "queen" else 0
	assert_gte(looks, 3)
	assert_eq(state.tier, 6)
	state.step = State.TOUR
	state.spins = 1
	state.honey = 0
	var small: Dictionary = State.spin(state, NONE, ["queen"], rng).chest
	assert_false(small.full)
	assert_eq(small.gold, State.SMALL_CHEST)
	assert_eq(small.look, "")
	assert_eq(state.tier, 5)


func test_joker_is_certain_after_dry_spins_and_pocket_is_limited() -> void:
	var state := State.start()
	state.bag = ["cookie", "cookie", "cookie", "cookie"]
	state.spins = 400
	var dry := 0
	for i in 400:
		var result := State.spin(state, NONE, [], rng)
		dry = 0 if result.jokers else dry + 1
		assert_lte(dry, State.DRY_SPINS)
	state.dry = State.DRY_SPINS
	state.spins = 1
	var full := {"slot": 3, "pick": 3, "bomb": 3, "color": 3}
	var result := State.spin(state, full, [], rng)
	assert_eq(result.won, [])
	assert_gte(result.gold, State.SPARE_GOLD)


func test_levels_offer_upgrades_first_and_stop_when_all_are_owned() -> void:
	var state := State.start()
	State.win(state, 0, State.xp_needed(1) + State.xp_needed(2) + 5, rng)
	assert_eq(state.level, 3)
	assert_eq(state.xp, 5)
	assert_eq(state.ups, 2)
	assert_eq(State.next(state), "upgrade")
	assert_eq(state.options.size(), 3)
	assert_false(State.choose(state, 5, rng))
	_finish_work(state)
	var owned := 0
	for id in state.upgrades:
		owned += state.upgrades[id]
	assert_eq(owned, 2)
	for id in Items.UPGRADES:
		state.upgrades[id] = Items.UPGRADES[id].most
	var gift := State.win(state, 0, State.xp_needed(3), rng)
	assert_eq(gift.gold, State.FULL_LEVEL_GOLD)
	assert_eq(state.ups, 0)
	assert_eq(State.windows(state), 4)
	assert_eq(State.spin(state, NONE, [], rng).shown.size(), 4)


func test_windmill_gives_one_free_spin_that_does_not_chain() -> void:
	var state := State.start()
	state.bag = ["windmill", "windmill", "windmill", "windmill"]
	state.spins = 1
	State.spin(state, NONE, [], rng)
	assert_eq(state.free, 1)
	State.spin(state, NONE, [], rng)
	assert_eq(state.free, 0)
	assert_eq(State.spin(state, NONE, [], rng), {})


func test_rescue_works_once_per_level_and_gives_a_useful_joker() -> void:
	var state := State.start()
	var wins := 0
	for level in range(1, 401):
		var result := State.rescue(state, level, ["bomb"], rng)
		assert_true(result.kind in ["", "bomb"])
		assert_eq(result.shown.count(result.shown[0]) == 3, not result.kind.is_empty())
		wins += 0 if result.kind.is_empty() else 1
		assert_eq(State.rescue(state, level, ["bomb"], rng), {})
	assert_between(wins / 400.0, State.RESCUE_CHANCE - 0.1, State.RESCUE_CHANCE + 0.1)
	assert_eq(State.rescue(state, 999, [], rng), {})
	assert_false(State.can_rescue(state, 0))


func test_saved_state_round_trips_and_broken_data_is_repaired() -> void:
	var state := State.start()
	for i in 3:
		State.win(state, 2, 200, rng)
	var text := JSON.stringify(state)
	assert_eq(State.parse(JSON.parse_string(text), 3), state)
	var fresh := State.start()
	assert_eq(State.parse(null, 0), fresh)
	assert_eq(State.parse(null, 9).spins, State.WELCOME_SPINS)
	var broken := State.parse({"level": -3, "xp": 1e9, "bag": ["yok", 5], "parts": "x", "step": 77, "tier": -1,
		"upgrades": {"arm": 99, "yok": 1}, "picks": [3, "part"], "options": ["yok"], "ups": 500, "spins": 2.5, "book": [null]}, 0)
	assert_eq(broken.level, 1)
	assert_eq(broken.xp, 0)
	assert_eq(broken.bag, Items.START_BAG)
	assert_eq(broken.upgrades, {})
	assert_false(broken.options.is_empty())
	_finish_work(broken)
	# 5. bölümde çevirme hakkı kalmamış kayıt takılmaz.
	assert_eq(State.next(State.parse({"step": 5}, 5)), "spin")


func test_xp_follows_measured_difficulty_and_survives_bad_values() -> void:
	var boxes := [range(20), range(20)]
	var easy := LevelXp.of({"columns": boxes, "difficulty": 0, "measured": {"random": 28, "careful": 100}})
	var hard := LevelXp.of({"columns": boxes, "difficulty": 2, "measured": {"random": 0, "careful": 78}})
	assert_eq(easy, 76)
	assert_eq(hard, 134)
	assert_eq(LevelXp.of({"columns": boxes}), easy)
	assert_eq(LevelXp.of({"columns": boxes, "measured": {"random": -50, "careful": "x"}}), 90)


func test_random_long_play_never_gets_stuck() -> void:
	var state := State.start()
	for level in 200:
		State.win(state, rng.randi_range(0, 3), rng.randi_range(40, 200), rng)
		_finish_work(state)
		assert_eq(State.next(state), "")
		assert_lte(state.parts.size(), State.PART_SLOTS)
		assert_gt(state.bag.size(), State.windows(state))
	assert_eq(state.tours, 40)
