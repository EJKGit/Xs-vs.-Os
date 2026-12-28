class_name SeasonScreen
extends Control
## The season between games: who you play next, the standings, and your schedule.

signal play
signal edit(what: String)
signal restart
signal leave

const GOLD := Color("#ffd166")
const DIM := Color(1, 1, 1, 0.55)
const NEXT := Rect2(56, 126, 316, 452)
const TABLE := Rect2(392, 126, 556, 452)
const LIST := Rect2(968, 126, 256, 452)

var season: Season
var spare := [0, 0]     ## skill points you have not spent: offense, defense
var sure := false
var font: Font

func _init(s: Season, unspent: Array) -> void:
	season = s
	spare = unspent
	size = Vector2(1280, 720)

func _ready() -> void:
	font = get_theme_default_font()
	UI.label(self, season.headline(), 38, Rect2(56, 52, 700, 54), HORIZONTAL_ALIGNMENT_LEFT)
	var foe := season.opponent()
	if foe > 0:
		var b := UI.button("Play", func(): play.emit(), 24)
		b.position = Vector2(NEXT.position.x + 24, NEXT.end.y - 88)
		b.size = Vector2(NEXT.size.x - 48, 64)
		add_child(b)
	var x := 56.0
	for c in [["offense", "Offense", spare[0]], ["plays", "Plays", 0], ["defense", "Defense", spare[1]], ["badge", Badge.my_name() if Badge.mine else "Name", 0]]:
		if foe < 0:
			break
		_bottom(c[1] + (" +%d" % c[2] if c[2] > 0 else ""), x, func(): edit.emit(c[0]), c[2] > 0)
		x += 158
	_bottom("New Season", 926, _again, foe < 0)
	_bottom("Menu", 1084, func(): leave.emit(), false)

func _bottom(text: String, x: float, action: Callable, lit: bool) -> Button:
	var b := UI.button(text, action, 17, lit)
	b.position = Vector2(x, 604)
	b.size = Vector2(140 if x != 926 else 146, 52)
	add_child(b)
	return b

## Asks once more before throwing away a season that is still going.
func _again() -> void:
	if season.stage == "over" or sure:
		restart.emit()
		return
	sure = true
	for c in get_children():
		if c is Button and c.text == "New Season":
			c.text = "Erase this one?"

func _box(r: Rect2) -> void:
	var b := StyleBoxFlat.new()
	b.bg_color = Color("#1b2e27")
	b.set_corner_radius_all(12)
	draw_style_box(b, r)

func _text(at: Vector2, words: String, px: int, c := Color.WHITE, wide := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(font, at, words, align, wide, px, c)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), TitleScreen.BOARD)
	for r in [NEXT, TABLE, LIST]:
		_box(r)
	_draw_next()
	_draw_table()
	_draw_list()

func _draw_next() -> void:
	var at := NEXT.position + Vector2(24, 0)
	var foe := season.opponent()
	if foe < 0:
		var won := season.champion == 0
		_text(at + Vector2(0, 70), "Champions!" if won else season.name_of(season.champion), 40, GOLD)
		if not won:
			_text(at + Vector2(0, 104), "won the championship", 19, DIM)
		_text(at + Vector2(0, 170), "You finished %s" % season.record_of(0), 22)
		_cup(NEXT.position + Vector2(NEXT.size.x / 2, 310), GOLD if won else Color(1, 1, 1, 0.22))
		return
	var r := season.rival(foe)
	draw_rect(Rect2(NEXT.position + Vector2(24, 28), Vector2(8, 92)), r.color.lightened(0.15))
	_text(at + Vector2(24, 48), ("Home" if season.at_home() else "Away") + (", division game" if Season.division_of(foe) == 0 and season.stage == "season" else ""), 16, DIM)
	_text(at + Vector2(24, 88), r.name, 34)
	stars(self, at + Vector2(33, 112), r.stars, 9)
	Badge.disc(self, r, Vector2(NEXT.end.x - 62, NEXT.position.y + 236 - 162), 36)
	_text(at + Vector2(0, 170), r.about, 19)
	_text(at + Vector2(0, 224), "Their record", 16, DIM)
	_text(at + Vector2(0, 252), season.record_of(foe), 26)
	_text(at + Vector2(142, 224), "Your record", 16, DIM)
	_text(at + Vector2(142, 252), season.record_of(0), 26)
	if spare[0] + spare[1] > 0:
		_text(at + Vector2(0, 318), "You have skill points to spend", 17, GOLD)

func _draw_table() -> void:
	var inside := season.playoff_teams() if season.results else []
	for d in 4:
		var x := TABLE.position.x + 8 + (d % 2) * 272
		var y := TABLE.position.y + 38 + (d / 2) * 210
		_text(Vector2(x + 16, y), Season.DIVISIONS[d], 19)
		_text(Vector2(x + 190, y), "W", 15, DIM, 34, HORIZONTAL_ALIGNMENT_CENTER)
		_text(Vector2(x + 222, y), "L", 15, DIM, 34, HORIZONTAL_ALIGNMENT_CENTER)
		var order := season.division(d)
		for n in 4:
			var i: int = order[n]
			var t: Dictionary = season.teams[i]
			var row := y + 40 + n * 37
			if i == 0:
				_glow(Rect2(x + 4, row - 24, 256, 34))
			var c := GOLD if i == 0 else Color.WHITE
			if i in inside:
				draw_circle(Vector2(x + 8, row - 6), 3.2, Color("#7be07b"))
			var b := season.badge_of(i)
			if b:
				Badge.disc(self, b, Vector2(x + 30, row - 6), 12)
			_text(Vector2(x + 48, row), season.name_of(i), 18, c, 142)
			if i > 0:
				stars(self, Vector2(x + 144, row - 6), t.stars, 4.6)
			_text(Vector2(x + 190, row), str(t.w), 19, c, 34, HORIZONTAL_ALIGNMENT_CENTER)
			_text(Vector2(x + 222, row), str(t.l), 19, c, 34, HORIZONTAL_ALIGNMENT_CENTER)
	draw_circle(Vector2(TABLE.position.x + 22, TABLE.end.y - 21), 3.5, Color("#7be07b"))
	_text(Vector2(TABLE.position.x + 34, TABLE.end.y - 16), "Playoffs", 15, DIM)

func _glow(r: Rect2) -> void:
	var b := StyleBoxFlat.new()
	b.bg_color = Color(GOLD, 0.14)
	b.set_corner_radius_all(6)
	draw_style_box(b, r)

func _draw_list() -> void:
	var x := LIST.position.x + 18
	var y := LIST.position.y + 38
	_text(Vector2(x, y), "Schedule", 19)
	var rows := []
	for w in season.weeks.size():
		rows.append([str(w + 1), Season._other(season.weeks[w]), w])
	var last := season.weeks.size()
	for k in 3:   # playoff games you have played or are about to
		var name: String = ["Qtr", "Semi", "Final"][k]
		if season.results.size() > last + k:
			var foe := Season._other(season.results[last + k].map(func(g): return [g[0], g[1]]))
			if foe > 0:
				rows.append([name, foe, last + k])
		elif season.stage == ["quarterfinal", "semifinal", "final"][k]:
			rows.append([name, season.opponent(), last + k])
	for n in rows.size():
		var row := y + 31 + n * 26
		var games: Array = season.weeks[rows[n][2]] if rows[n][2] < last else (season.results[rows[n][2]] if rows[n][2] < season.results.size() else season.pairs)
		var home := games.any(func(g): return g[0] == 0)
		var now: bool = rows[n][2] == season.results.size() and season.stage != "over"
		if now:
			_glow(Rect2(LIST.position.x + 8, row - 19, LIST.size.x - 16, 26))
		_text(Vector2(x, row), rows[n][0], 14, DIM)
		_text(Vector2(x + 40, row), ("" if home else "at ") + season.name_of(rows[n][1]), 17, GOLD if now else Color.WHITE)
		if rows[n][2] < season.results.size():
			for g in season.results[rows[n][2]]:
				if 0 in [g[0], g[1]]:
					var us: int = g[2] if g[0] == 0 else g[3]
					var them: int = g[3] if g[0] == 0 else g[2]
					_text(Vector2(x + 138, row), "W" if us > them else "L", 17, Color("#7be07b") if us > them else Color("#ff6b5e"), 24, HORIZONTAL_ALIGNMENT_CENTER)
					_text(Vector2(x + 158, row), "%d-%d" % [us, them], 15, Color.WHITE, 62, HORIZONTAL_ALIGNMENT_RIGHT)

## A row of five stars, filled up to n.
static func stars(on: CanvasItem, at: Vector2, n: int, r: float) -> void:
	for i in 5:
		var pts := PackedVector2Array()
		for k in 10:
			pts.append(at + Vector2(i * r * 2.35, 0) + Vector2(0, -(r if k % 2 == 0 else r * 0.45)).rotated(k * PI / 5))
		on.draw_colored_polygon(pts, GOLD if i < n else Color(1, 1, 1, 0.16))

func _cup(at: Vector2, c: Color) -> void:
	draw_colored_polygon(PackedVector2Array([at + Vector2(-46, -60), at + Vector2(46, -60), at + Vector2(32, 6), at + Vector2(10, 26), at + Vector2(-10, 26), at + Vector2(-32, 6)]), c)
	for s in [-1, 1]:
		draw_arc(at + Vector2(s * 48, -34), 20, 0, TAU, 30, c, 8, true)
	draw_rect(Rect2(at + Vector2(-7, 24), Vector2(14, 28)), c)
	draw_rect(Rect2(at + Vector2(-34, 50), Vector2(68, 16)), c)
