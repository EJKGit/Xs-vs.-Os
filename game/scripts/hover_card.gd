class_name HoverCard
extends Control
## Shows a player's name and skills when you point at him.

const WIDE := 176.0

var team: Team
var id := ""

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 10
	visible = false

## Shows the player next to a spot on the screen. An empty id hides the card.
func show_for(your_team: Team, who: String, at: Vector2) -> void:
	visible = who != ""
	if not visible:
		return
	team = your_team
	id = who
	size = Vector2(WIDE, 58 + 24 * team.skills[id].size())
	position = at + Vector2(24, -size.y / 2)
	if position.x + WIDE > 1116:
		position.x = at.x - WIDE - 24
	position = position.clamp(Vector2(8, 8), Vector2(1272, 712) - size)
	queue_redraw()

func _draw() -> void:
	var font := get_theme_default_font()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.05, 0.1, 0.08, 0.96)
	box.border_color = Color(1, 1, 1, 0.35)
	box.set_border_width_all(1)
	box.set_corner_radius_all(6)
	draw_style_box(box, Rect2(Vector2.ZERO, size))
	draw_string(font, Vector2(12, 24), team.name_of(id), HORIZONTAL_ALIGNMENT_LEFT, WIDE - 20, 17, Color.WHITE)
	if team.names[id] != "":
		draw_string(font, Vector2(12, 42), Team.NAMES[team.kinds[id]], HORIZONTAL_ALIGNMENT_LEFT, WIDE - 20, 12, Color(1, 1, 1, 0.6))
	var y := 66.0
	for s in team.skills[id]:
		draw_string(font, Vector2(12, y), Team.LABELS[s], HORIZONTAL_ALIGNMENT_LEFT, 90, 13, Color(1, 1, 1, 0.85))
		for i in Team.MOST:
			var r := Rect2(104 + i * 12, y - 10, 10, 10)
			draw_rect(r, Color("#ffd166") if i < team.skills[id][s] else Color(1, 1, 1, 0.14))
		y += 24
