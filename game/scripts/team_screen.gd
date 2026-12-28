class_name TeamScreen
extends Control
## Pick your five flex men and spend your skill points.

signal done
signal cleared

const CARD := Vector2(196, 254)
const GOLD := Color("#ffd166")
const DARK := Color("#10201a")

var team: Team
var rows: Array[HBoxContainer] = []
var points: Label
var go: Button

func _init(t: Team) -> void:
	team = t

func _ready() -> void:
	size = Vector2(1280, 720)
	points = UI.label(self, "", 44, Rect2(0, 18, 1280, 56))
	for i in 2:
		var row := HBoxContainer.new()
		row.position = Vector2(0, 80 + i * (CARD.y + 10))
		row.size = Vector2(1280, CARD.y)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 10)
		add_child(row)
		rows.append(row)
	var wipe := UI.button("Reset", func(): cleared.emit(), 16, false)
	wipe.position = Vector2(1122, 622)
	wipe.size = Vector2(120, 54)
	add_child(wipe)
	go = UI.button("Start" if team.order == Team.DEFENDERS else "Draw your plays", func(): done.emit())
	go.position = Vector2(500, 622)
	go.size = Vector2(280, 54)
	add_child(go)
	_fill()

func _fill() -> void:
	for row in rows:
		for c in row.get_children():
			row.remove_child(c)
			c.queue_free()
	for i in team.order.size():
		rows[0 if i < 6 else 1].add_child(_card(team.order[i]))
	_refresh()

func _card(id: String) -> Control:
	var kind: String = team.kinds[id]
	var card := Panel.new()
	card.custom_minimum_size = CARD
	var box := StyleBoxFlat.new()
	box.bg_color = DARK
	box.set_corner_radius_all(8)
	card.add_theme_stylebox_override("panel", box)
	var mark := Mark.new()
	mark.color = Team.color_for(id)
	mark.filled = id in Team.CATCHERS
	mark.is_x = id in Team.DEFENDERS
	mark.position = Vector2(30, 32)
	mark.scale = Vector2(0.72, 0.72)
	card.add_child(mark)
	UI.label(card, "Flex" if id in Team.CATCHERS else Team.NAMES[kind], 16, Rect2(56, 9, CARD.x - 62, 24), HORIZONTAL_ALIGNMENT_LEFT)
	card.add_child(_name_box(id))
	if id in Team.CATCHERS:
		var kinds := HBoxContainer.new()
		kinds.position = Vector2(12, 70)
		kinds.size = Vector2(CARD.x - 24, 28)
		kinds.add_theme_constant_override("separation", 3)
		for k in ["WR", "RB", "TE"]:
			var b := UI.button(k, _switch.bind(id, k), 13, k == kind)
			b.custom_minimum_size = Vector2(0, 28)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			kinds.add_child(b)
		card.add_child(kinds)
	var y := 106.0 if id in Team.CATCHERS else 76.0
	for s in Team.SKILLS[kind]:
		UI.label(card, Team.LABELS[s], 14, Rect2(13, y, CARD.x - 24, 22), HORIZONTAL_ALIGNMENT_LEFT)
		var pips := Pips.new()
		pips.team = team
		pips.id = id
		pips.skill = s
		pips.position = Vector2(12, y + 21)
		pips.changed.connect(_refresh)
		card.add_child(pips)
		y += 48
	return card

func _name_box(id: String) -> LineEdit:
	var box := LineEdit.new()
	box.text = team.names[id]
	box.placeholder_text = "Name"
	box.max_length = 14
	box.alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.position = Vector2(54, 35)
	box.size = Vector2(CARD.x - 66, 27)
	box.focus_mode = Control.FOCUS_CLICK
	box.context_menu_enabled = false
	box.add_theme_font_size_override("font_size", 14)
	for s in ["normal", "focus"]:
		var look := StyleBoxFlat.new()
		look.bg_color = Color(1, 1, 1, 0.07)
		look.set_corner_radius_all(5)
		look.border_color = GOLD
		look.set_border_width_all(1 if s == "focus" else 0)
		box.add_theme_stylebox_override(s, look)
	box.text_changed.connect(func(t: String): team.names[id] = t.strip_edges())
	box.text_submitted.connect(func(_t: String): box.release_focus())
	return box

## Clicking anywhere else finishes typing a name.
func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		var typing := get_viewport().gui_get_focus_owner()
		if typing is LineEdit and not typing.get_global_rect().has_point(e.position):
			typing.release_focus()

## Changing what a player is keeps the points he already has.
func _switch(id: String, kind: String) -> void:
	team.kinds[id] = kind
	_fill()

func _refresh() -> void:
	var n := team.left()
	points.text = str(n)
	points.add_theme_color_override("font_color", GOLD if n else Color("#7be07b"))
	go.disabled = n > 0

## The player's O.
class Mark extends Node2D:
	var color := Color.WHITE
	var filled := false
	var is_x := false
	func _draw() -> void:
		if is_x:
			for d in [Vector2(1, 1), Vector2(1, -1)]:
				draw_line(-d * 17, d * 17, Color("#ff8a7a"), 7, true)
			return
		if filled:
			draw_circle(Vector2.ZERO, 13, color)
		draw_arc(Vector2.ZERO, 21, 0, TAU, 40, Color.WHITE, 6, true)

## Five boxes. Click one to set the skill there, or click the last filled box to take a point back.
class Pips extends Control:
	signal changed
	var team: Team
	var id := ""
	var skill := ""
	var over := 0
	const W := 34.4
	func _init() -> void:
		size = Vector2(W * 5, 24)
		custom_minimum_size = size
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouse:
			over = clampi(int(e.position.x / W) + 1, 1, 5)
			queue_redraw()
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var now: int = team.skills[id][skill]
			team.put(id, skill, over - 1 if over == now else over)
			changed.emit()
	func _notification(what: int) -> void:
		if what == NOTIFICATION_MOUSE_EXIT:
			over = 0
			queue_redraw()
	func _draw() -> void:
		var now: int = team.skills[id][skill]
		for i in 5:
			var r := Rect2(i * W + 1.5, 2, W - 3, 18)
			if i < now:
				draw_rect(r, Color("#ffd166"))
			else:
				draw_rect(r, Color(1, 1, 1, 0.20 if i < over else 0.08))
				draw_rect(r, Color(1, 1, 1, 0.3), false, 1)
