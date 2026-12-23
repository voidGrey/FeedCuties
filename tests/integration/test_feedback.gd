extends GutTest


func test_every_sound_is_short_and_music_loops() -> void:
	for sound in Feedback.SOUNDS:
		assert_between(Feedback.SOUNDS[sound].get_length(), 0.03, 2.5, sound)
	assert_true(Feedback.MUSIC.loop)
	assert_eq(Feedback._voices.bus, &"SFX")
	assert_eq(Feedback._music.bus, &"Music")


func test_repeated_sound_is_throttled() -> void:
	Feedback._last.erase("strike")
	assert_true(Feedback.play("strike"))
	assert_false(Feedback.play("strike"))
	Feedback._last["strike"] -= 1000
	assert_true(Feedback.play("strike"))


func test_vibration_follows_the_saved_setting() -> void:
	var config := ConfigFile.new()
	config.load(Feedback.SETTINGS_PATH)
	var saved: bool = config.get_value("preferences", "vibration", true)
	for enabled in [false, true]:
		config.set_value("preferences", "vibration", enabled)
		assert_eq(config.save(Feedback.SETTINGS_PATH), OK)
		assert_eq(Feedback.can_vibrate(), enabled)
	config.set_value("preferences", "vibration", saved)
	config.save(Feedback.SETTINGS_PATH)
