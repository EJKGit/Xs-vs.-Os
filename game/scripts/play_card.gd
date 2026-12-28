class_name PlayCard
extends Button
## A small chalk drawing of one of your plays.

const EDGE := 13.0      ## clear space around the drawing, so arrows never touch the edge

var play := {}
var number := 1
var lit := false
var deep := 20.0        ## yards shown past the line. Grows to fit the deepest route

func setup(p: Dictionary, n: int, area: Vector2) -> void:
	play = p
	number = n
	clip_contents = true
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = area
	size = area
	for s in ["normal", "hover", "pressed", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color("#2a5043") if s == "hover" else Color("#10201a")
		box.set_corner_radius_all(6)
		add_theme_stylebox_override(s, box)

func _spot(p: Vector2) -> Vector2:
	var line := size.y * 0.72
	var up := (line - EDGE) / deep
	var down := (size.y - line - 7) / 9.5
	return Vector2(size.x / 2 + p.x * (size.x - EDGE * 2) / Field.WIDTH, line - p.y * (up if p.y > 0 else down))

func _draw() -> void:
	deep = 20.0
	if not play.is_empty():
		for i in play.spots.size():
			for p in Team.path(play, i):
				deep = maxf(deep, p.y)
	draw_line(_spot(Vector2(-26, 0)), _spot(Vector2(26, 0)), Color(1, 1, 1, 0.3), 1)
	draw_string(get_theme_font("font"), Vector2(8, 20), str(number), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.8))
	if lit:
		draw_rect(Rect2(Vector2.ONE, size - Vector2(2, 2)), Color("#ffd166"), false, 2)
	if play.is_empty():
		return
	if play.get("rpo", false):
		draw_string(get_theme_font("font"), Vector2(size.x - 38, 19), "RPO", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#ffd166"))
	for i in play.spots.size():
		var c := Team.color_for("S%d" % (i + 1))
		var at: Vector2 = play.spots[i]
		var line := PackedVector2Array(Team.path(play, i).map(_spot))
		if line.size() > 1:
			Field.route(self, line, c, 2, 5)
		if play.run and play.handoff == i:
			draw_dashed_line(_spot(Team.SPOTS.QB), _spot(at), Color.WHITE, 1.5, 3)
		draw_circle(_spot(at), 3.5, c)
	for id in Team.SPOTS:
		draw_arc(_spot(Team.SPOTS[id]), 3, 0, TAU, 12, Color.WHITE, 1.5, true)
