class_name TitleScreen
extends Control
## The main menu: the choices on the left, and a play drawing itself on the right.

signal chosen(mode: int, minutes: int)
signal help
signal name_team

const BOARD := Color("#14231d")
const CHALK := Color(1, 1, 1, 0.9)
const GOLD := Color("#ffd166")
const SPOT := Vector2(905, 452)     ## where the ball sits in the drawing
const YARD := 21.0
const SHOW := 5.5                   ## seconds each play stays up
const DRAW_TIME := 1.6

const LINE := [Vector2(-3.8, -1.2), Vector2(-1.9, -1.05), Vector2(0, -0.95), Vector2(1.9, -1.05), Vector2(3.8, -1.2), Vector2(0, -5)]
const DEFENSE := [Vector2(-4.9, 1.2), Vector2(-1.3, 1.2), Vector2(1.4, 1.2), Vector2(4.9, 1.2), Vector2(-3, 5), Vector2(3, 5),
	Vector2(-13, 5.5), Vector2(13, 5.5), Vector2(8, 5), Vector2(-6, 13), Vector2(6, 13)]
## Each play: where the five start, and their routes from there.
const PLAYS := [
	[[Vector2(-13, -1), Vector2(-2.6, -5.8), Vector2(5.8, -1.2), Vector2(9.5, -1.6), Vector2(13, -1)],
		[[Vector2(0, 12), Vector2(6, 18)], [Vector2(-5, 4), Vector2(-9, 5)], [Vector2(0, 7), Vector2(-8, 9)], [Vector2(0, 15)], [Vector2(0, 10), Vector2(-4, 8)]]],
	[[Vector2(-13, -1), Vector2(0, -8.4), Vector2(5.8, -1.2), Vector2(-9.5, -1.6), Vector2(13, -1)],
		[[Vector2(0, 5)], [Vector2(4, 5), Vector2(7.5, 9), Vector2(8, 22)], [], [Vector2(0, 5)], [Vector2(0, 5)]]],
	[[Vector2(-13, -1), Vector2(-2.6, -5.8), Vector2(7.5, -1.4), Vector2(10.2, -1.6), Vector2(13, -1)],
		[[Vector2(0, 4), Vector2(9, 9)], [Vector2(-6, 5)], [Vector2(0, 5), Vector2(5, 6)], [Vector2(0, 9), Vector2(-9, 15)], [Vector2(0, 19)]]],
]

var now := 0
var time := 0.0
var length := 180.0
var list: VBoxContainer

func _init(quarter: float) -> void:
	length = quarter
	size = Vector2(1280, 720)

func _ready() -> void:
	var title := UI.label(self, "Xs and Os", 78, Rect2(96, 92, 520, 110), HORIZONTAL_ALIGNMENT_LEFT)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	list = VBoxContainer.new()
	list.position = Vector2(100, 238)
	list.size = Vector2(320, 0)
	list.add_theme_constant_override("separation", 12)
	add_child(list)
	main_choices()

func _clear() -> void:
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()

func _add(text: String, action: Callable, lit := false) -> Button:
	var b := UI.button(text, action, 21, lit)
	b.custom_minimum_size = Vector2(320, 56)
	list.add_child(b)
	return b

func main_choices() -> void:
	_clear()
	_add("Online", chosen.emit.bind(3, 0), true)
	_add("Solo", _solo)
	_add("Testing", _testing)
	_add("My Team", name_team.emit)
	_add("How to Play", help.emit)

## Practice: run your plays as often as you like.
func _testing() -> void:
	_clear()
	_add("Offense", chosen.emit.bind(0, 0), true)
	_add("Defense", chosen.emit.bind(1, 0), true)
	_add("Back", main_choices)

func _solo() -> void:
	_clear()
	_add("Single Game", _lengths.bind(2), true)
	_add("Season", func():
		if Season.exists():
			chosen.emit(4, 0)
		else:
			_lengths(4), true)
	_add("Back", main_choices)

func new_season() -> void:
	_lengths(4)

## Quarter length, for a single game (2) or a new season (4).
func _lengths(what: int) -> void:
	_clear()
	UI.label(list, "Minutes per quarter", 17, Rect2(), HORIZONTAL_ALIGNMENT_LEFT)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	list.add_child(row)
	for n in [2, 3, 5, 10, 15]:
		var b := UI.button(str(n), func():
			length = n * 60.0
			_lengths(what), 20, n * 60.0 == length)
		b.custom_minimum_size = Vector2(57, 56)
		row.add_child(b)
	_add("Play" if what == 2 else "Start Season", func(): chosen.emit(what, roundi(length / 60)), true)
	_add("Back", _solo)

func _process(delta: float) -> void:
	time += delta
	if time > SHOW:
		time = 0
		now = (now + 1) % PLAYS.size()
	queue_redraw()

func _at(p: Vector2) -> Vector2:
	return SPOT + Vector2(p.x, -p.y) * YARD

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BOARD)
	# A few chalk yard lines behind the play.
	for y in [-10, -5, 0, 5, 10, 15, 20]:
		draw_line(Vector2(590, _at(Vector2(0, y)).y), Vector2(1220, _at(Vector2(0, y)).y), Color(1, 1, 1, 0.07 if y != 0 else 0.22), 2)
	var fade := minf(clampf(time * 3, 0, 1), clampf((SHOW - time) * 3, 0, 1))
	var play: Array = PLAYS[now]
	for p in DEFENSE:
		var s := _at(p)
		var c := Color("#ff8a7a", 0.85)
		draw_line(s - Vector2(9, 9), s + Vector2(9, 9), c, 4.5, true)
		draw_line(s + Vector2(-9, 9), s + Vector2(9, -9), c, 4.5, true)
	for i in 5:
		var path := [play[0][i]]
		for r in play[1][i]:
			path.append(play[0][i] + r)
		var line := _part(path, clampf((time - 0.35 - i * 0.12) / DRAW_TIME, 0, 1))
		if line.size() > 1:
			Field.route(self, line, Color(Team.color_for("S%d" % (i + 1)), fade), 4, 11)
	for p in LINE:
		_o(_at(p), Color.TRANSPARENT, 1.0)
	for i in 5:
		_o(_at(play[0][i]), Team.color_for("S%d" % (i + 1)), fade)

func _o(s: Vector2, fill: Color, a: float) -> void:
	draw_circle(s, 11, BOARD)
	draw_circle(s, 6, Color(fill, fill.a * a))
	draw_arc(s, 11, 0, TAU, 28, Color(CHALK, CHALK.a * a), 3.5, true)

## The first part of a path, so it looks like it is being drawn.
func _part(path: Array, share: float) -> PackedVector2Array:
	var line := PackedVector2Array()
	if share <= 0 or path.size() < 2:
		return line
	var total := 0.0
	for i in range(1, path.size()):
		total += path[i].distance_to(path[i - 1])
	var left := total * share
	line.append(_at(path[0]))
	for i in range(1, path.size()):
		var leg: float = path[i].distance_to(path[i - 1])
		if left <= leg:
			line.append(_at(path[i - 1].lerp(path[i], left / leg)))
			break
		line.append(_at(path[i]))
		left -= leg
	return line
