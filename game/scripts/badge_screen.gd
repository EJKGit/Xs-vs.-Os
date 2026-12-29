class_name BadgeScreen
extends Control
## Name your team and pick its logo and color, with a look at your home field.

signal done

const GOLD := Color("#ffd166")
const FIELD := Rect2(60, 130, 420, 430)
const PICKS := Vector2(520, 200)
const STEP := 54.0

var badge := {}
var entry: LineEdit
var go: Button

func _init() -> void:
	size = Vector2(1280, 720)
	badge = Badge.mine.duplicate() if Badge.mine else {"name": "", "logo": "star", "color": Badge.COLORS[5]}

func _ready() -> void:
	UI.label(self, "My Team", 38, Rect2(60, 50, 500, 54), HORIZONTAL_ALIGNMENT_LEFT)
	entry = LineEdit.new()
	entry.text = badge.name
	entry.placeholder_text = "Team name"
	entry.max_length = Badge.LONGEST
	entry.position = Vector2(520, 126)
	entry.size = Vector2(700, 60)
	entry.context_menu_enabled = false
	entry.add_theme_font_size_override("font_size", 28)
	entry.text_changed.connect(func(t: String):
		badge.name = t.strip_edges()
		_changed())
	entry.text_submitted.connect(func(_t: String): entry.release_focus())
	add_child(entry)
	go = UI.button("Done", func():
		Badge.keep(badge)
		done.emit(), 22)
	go.position = Vector2(960, 646)
	go.size = Vector2(260, 56)
	add_child(go)
	_changed()
	if badge.name == "":
		entry.grab_focus()

func _changed() -> void:
	go.disabled = badge.name == ""
	queue_redraw()

static func _logo_at(i: int) -> Vector2:
	return PICKS + Vector2(26 + (i % 13) * STEP, 26 + (i / 13) * 48)

func _color_at(i: int) -> Vector2:
	return PICKS + Vector2(26 + i * 72, 8 * 48 + 32)

func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		return
	entry.release_focus()
	for i in Badge.LOGOS.size():
		if e.position.distance_to(_logo_at(i)) < 26:
			badge.logo = Badge.LOGOS[i]
	for i in Badge.COLORS.size():
		if e.position.distance_to(_color_at(i)) < 25:
			badge.color = Badge.COLORS[i]
	_changed()

static func _all_logos(on: CanvasItem) -> void:
	for i in Badge.LOGOS.size():
		var at := _logo_at(i) - PICKS
		on.draw_circle(at, 22.5, Color("#22352d"))
		Badge.logo(on, Badge.LOGOS[i], at, 15.5, Color(0.78, 0.84, 0.8), Color("#22352d"))

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), TitleScreen.BOARD)
	# Your home field.
	var r := FIELD
	for i in 6:
		draw_rect(Rect2(r.position.x, r.position.y + 130 + i * 50, r.size.x, 50), Turf.GRASS[i % 2])
	draw_rect(Rect2(r.position, Vector2(r.size.x, 130)), badge.color)
	Turf.lettering(self, badge.name, r.position + Vector2(r.size.x / 2, 65), r.size.x - 40, 76)
	for i in 7:
		var y := r.position.y + 130 + i * 50
		draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Color(1, 1, 1, 0.8 if i == 0 else 0.35), 5 if i == 0 else 2)
	Turf.emblem(self, badge, r.position + Vector2(r.size.x / 2, 280), 84)
	draw_rect(r, Color(1, 1, 1, 0.5), false, 3)
	var area := Vector2(13 * STEP, 8 * 48 + 4)
	draw_texture_rect(Badge.sheet("all", area, _all_logos), Rect2(PICKS, area), false)
	var at := _logo_at(Badge.LOGOS.find(badge.logo))
	draw_circle(at, 22.5, badge.color)
	draw_arc(at, 23.5, 0, TAU, 40, GOLD, 3.5, true)
	Badge.logo(self, badge.logo, at, 15.5, Color.WHITE, badge.color)
	for i in Badge.COLORS.size():
		draw_circle(_color_at(i), 19, Badge.COLORS[i])
		if badge.color == Badge.COLORS[i]:
			draw_arc(_color_at(i), 23, 0, TAU, 32, GOLD, 3.5, true)
