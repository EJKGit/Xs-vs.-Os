class_name UI
## Shared look for text and buttons.

static func label(parent: Node, text: String, px: int, area: Rect2, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", px)
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.position = area.position
	l.size = area.size
	parent.add_child(l)
	return l

## A gold button, or a dark one when lit is false.
static func button(text: String, action: Callable, px := 19, lit := true) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", px)
	for s in ["normal", "hover", "pressed", "disabled"]:
		var look := StyleBoxFlat.new()
		look.set_corner_radius_all(6)
		look.content_margin_top = 2
		look.content_margin_bottom = 2
		if lit:
			look.bg_color = {"normal": Color("#ffd166"), "disabled": Color("#2a3d35")}.get(s, Color("#ffe19a"))
		else:
			look.bg_color = {"normal": Color("#2a3d35"), "disabled": Color("#1c2b25")}.get(s, Color("#3c5a4e"))
		b.add_theme_stylebox_override(s, look)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, Color("#14211c") if lit else Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.3))
	b.pressed.connect(action)
	return b
