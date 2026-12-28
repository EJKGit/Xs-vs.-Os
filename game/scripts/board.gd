class_name Board
extends Control
## Score, timeouts and clocks on the right side. Drives show only your timeouts.

const DIM := Color(1, 1, 1, 0.45)
const GOLD := Color("#ffd166")

var game: Game
var badges := [{}, {}]     ## each side's name, logo and color, if it has one
var left := 3              ## your timeouts
var play_clock := false    ## show the play clock, between plays

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(1122, 52)
	size = Vector2(156, 260)

func _draw() -> void:
	if game == null:
		_dots(20, left, 3)
		return
	var font := get_theme_default_font()
	for i in 2:
		var y := 18.0 + i * 82
		_text(font, y, badges[i].name if badges[i] else game.names[i], 16, Color.WHITE if game.side == i else DIM)
		if badges[i]:
			Badge.disc(self, badges[i], Vector2(28, y + 20), 15)
		_text(font, y + 30, str(game.score[i]), 30, Color.WHITE)
		_dots(y + 46, game.timeouts[i], 3)
	_text(font, 192, game.clock_text(), 22, Color.WHITE if game.ticking else DIM)
	if play_clock:
		var n := ceili(game.play_clock)
		_text(font, 220, str(n), 18, Color("#ff6b5e") if n <= 5 else DIM)

func _text(font: Font, y: float, words: String, px: int, c: Color) -> void:
	draw_string(font, Vector2(0, y), words, HORIZONTAL_ALIGNMENT_CENTER, size.x, px, c)

## One mark for each timeout. Used ones go dark.
func _dots(y: float, have: int, most: int) -> void:
	for i in most:
		draw_rect(Rect2(size.x / 2 + (i - most / 2.0) * 22 + 3, y, 16, 4), GOLD if i < have else Color(1, 1, 1, 0.15))
