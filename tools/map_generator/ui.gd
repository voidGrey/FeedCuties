extends RefCounted

## Atölye panellerinin ortak görünümü. Renk, boşluk ve düğme ölçüleri yalnızca burada durur.
const ACCENT := "147c72"
const CARD := "1c2534"
const BACKGROUND := "10141d"
const ICONS := "res://tools/map_generator/icons/%s.svg"


static func style() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 15
	for type in ["Button", "OptionButton", "MenuButton"]:
		for state in ["normal", "hover", "pressed", "disabled"]:
			var tint: String = {"normal": "303b50", "hover": "435675", "pressed": "146f69", "disabled": "252e3e"}[state]
			theme.set_stylebox(state, type, surface(tint, 6))
	for type in ["LineEdit", "TextEdit"]:
		theme.set_stylebox("normal", type, surface("101721", 6))
		theme.set_stylebox("read_only", type, surface("121a27", 6))
		theme.set_color("font_readonly_color", type, Color("bbcfdf"))
	theme.set_stylebox("panel", "AcceptDialog", surface(BACKGROUND, 12, 0))
	for state in ["embedded_border", "embedded_unfocused_border"]:
		var frame := surface("364357", 0, 8)
		frame.set_expand_margin_all(2)
		frame.expand_margin_top = 32
		theme.set_stylebox(state, "Window", frame)
	for state in ["selected", "selected_focus", "hovered_selected", "hovered_selected_focus"]:
		theme.set_stylebox(state, "Tree", surface("2b4a63", 0, 4))
	theme.set_stylebox("panel", "Tree", surface("101721", 4))
	return theme


static func surface(tint: String, padding: int, radius := 6) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(tint)
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(padding)
	return box


static func icon(name: String) -> Texture2D:
	return load(ICONS % name)


static func swatch(tint: Color, side := 16) -> ImageTexture:
	var image := Image.create(side, side, false, Image.FORMAT_RGB8)
	image.fill(tint)
	return ImageTexture.create_from_image(image)


static func split(parent: Node, vertical: bool, offset: int) -> SplitContainer:
	var container := SplitContainer.new()
	container.vertical = vertical
	container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	container.add_theme_constant_override("separation", 12)
	container.dragger_visibility = SplitContainer.DRAGGER_VISIBLE
	container.add_theme_stylebox_override("split_bar_background", surface("364357", 0, 4))
	parent.add_child(container)
	container.split_offset = offset
	return container


static func card(parent: Node, minimum: int) -> VBoxContainer:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", surface(CARD, 13, 10))
	parent.add_child(frame)
	return column(frame, minimum)


## Kaydırılabilen dar yan panel.
static func side(parent: Node, width: int) -> VBoxContainer:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", surface(CARD, 10, 8))
	parent.add_child(frame)
	var area := scroll(frame)
	area.custom_minimum_size.x = width
	var content := column(area, 0, 7)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return content


static func scroll(parent: Node) -> ScrollContainer:
	var area := ScrollContainer.new()
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(area)
	return area


static func row(parent: Node, separation := 12) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	parent.add_child(box)
	return box


static func column(parent: Node, width := 0, separation := 9) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = width
	box.add_theme_constant_override("separation", separation)
	parent.add_child(box)
	return box


static func fold(parent: Node, caption: String, closed := false) -> VBoxContainer:
	var group := FoldableContainer.new()
	group.title = caption
	group.folded = closed
	parent.add_child(group)
	return column(group, 0, 5)


static func label(parent: Node, caption: String, font_size := 15) -> Label:
	var text := Label.new()
	text.text = caption
	text.add_theme_font_size_override("font_size", font_size)
	text.add_theme_color_override("font_color", Color("cedded"))
	parent.add_child(text)
	return text


static func button(parent: Node, caption: String, action: Callable, primary := false) -> Button:
	var control := Button.new()
	control.text = caption
	control.custom_minimum_size.y = 32
	control.pressed.connect(action)
	if primary:
		control.add_theme_stylebox_override("normal", surface(ACCENT, 8, 7))
		control.add_theme_stylebox_override("hover", surface("19968a", 8, 7))
	parent.add_child(control)
	return control


static func text_area(parent: Node, area: TextEdit) -> void:
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	area.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(area)


static func tool_button(parent: Node, caption: String, icon_name: String, action: Callable, primary := false) -> Button:
	var control := button(parent, caption, action, primary)
	control.icon = icon(icon_name)
	control.alignment = HORIZONTAL_ALIGNMENT_LEFT
	return control


## Rakam tuşunun sıfırdan başlayan sırası. Başka tuşta veya Ctrl/Alt ile -1.
static func digit(event: InputEventKey) -> int:
	if event.ctrl_pressed or event.alt_pressed or event.keycode < KEY_1 or event.keycode > KEY_9:
		return -1
	return event.keycode - KEY_1
