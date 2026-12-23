extends SceneTree

## Şans makinesinin sayılarını dener. Rastgele ve düşünerek seçen iki oyuncunun kazançlarını yazar.
## Kullanım: godot --headless -s tools/luck_balance.gd [-- random | careful]
const State := preload("res://src/core/luck/luck_state.gd")
const PLAYERS := 200
const TOURS := 14
## Oyuncunun bölüm başına harcadığı joker payı. Cep sürekli dolu kalmasın diye.
const JOKER_USE := 0.8


func _init() -> void:
	var asked := OS.get_cmdline_user_args()
	for careful in [false, true]:
		if asked and not ("careful" if careful else "random") in asked:
			continue
		print("Düşünerek seçen" if careful else "Rastgele seçen")
		var rows := []
		for i in TOURS:
			rows.append({"jokers": 0, "gold": 0, "honey": 0, "goal": 0, "full": 0, "spins": 0, "level": 0, "look": 0, "combo": 0, "discovered": 0})
		for player in PLAYERS:
			_play(player, careful, rows)
		for i in TOURS:
			var r: Dictionary = rows[i]
			var levels := PLAYERS * State.TOUR
			print("tur %2d  joker/bölüm %.2f  gold/bölüm %3d  bal %3d / %3d  dolu %%%2d  çevirme/bölüm %.1f  seviye %.1f  süs %.2f  birleşim/tur %.2f  keşif %.2f" % [
				i + 1, float(r.jokers) / levels, r.gold / levels, r.honey / PLAYERS, r.goal / PLAYERS, 100 * r.full / PLAYERS,
				float(r.spins) / levels, float(r.level) / PLAYERS, float(r.look) / PLAYERS, float(r.combo) / PLAYERS, float(r.discovered) / PLAYERS])
	quit()


func _play(player: int, careful: bool, rows: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = player + 1
	var state := State.start()
	var stock := {"slot": 1, "pick": 1, "bomb": 1, "color": 1}
	var missing := ["a", "b", "c", "d", "e"]
	for tour in TOURS:
		var row: Dictionary = rows[tour]
		for level in State.TOUR:
			var difficulty: int = [0, 1, 1, 2, 1][level]
			if rng.randf() < JOKER_USE:
				var held := stock.keys().filter(func(kind): return stock[kind] > 0)
				if held:
					stock[held[rng.randi_range(0, held.size() - 1)]] -= 1
			row.gold += State.win(state, difficulty, [76, 69, 84, 151][difficulty], rng).gold
			while not State.next(state).is_empty():
				if State.next(state) != "spin":
					State.choose(state, _choice(state, careful, rng), rng)
					continue
				var result := State.spin(state, stock, missing, rng)
				row.spins += 1
				row.jokers += result.won.size()
				row.gold += result.gold
				row.combo += 1 if result.combo else 0
				row.discovered += 1 if result.discovered else 0
				for kind in result.won:
					stock[kind] += 1
				if result.has("chest"):
					row.honey += result.chest.honey
					row.goal += result.chest.goal
					row.full += 1 if result.chest.full else 0
					if result.chest.look:
						missing.erase(result.chest.look)
						row.look += 1
		row.level += state.level


# Seçeneği ekleyip turun kalanına yetecek kadar çevirir, en çok balı getireni alır.
func _choice(state: Dictionary, careful: bool, rng: RandomNumberGenerator) -> int:
	if not careful or State.next(state) == "upgrade":
		return rng.randi_range(0, state.options.size() - 1)
	var best := 0
	var highest := -1.0
	for index in state.options.size():
		var copy: Dictionary = state.duplicate(true)
		State.choose(copy, index, rng)
		copy.ups = 0
		var before: int = copy.honey
		copy.step = 1
		copy.spins = 8 * (3 if "crank" in copy.parts else 2)
		copy.free = 0
		while State.next(copy) == "spin":
			copy.growth = state.growth + 4
			State.spin(copy, {}, [], rng)
		if copy.honey - before > highest:
			highest = copy.honey - before
			best = index
	return best
