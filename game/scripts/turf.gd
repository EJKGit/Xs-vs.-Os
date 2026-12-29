class_name Turf
## Draws the field and everything around it. The Field calls paint() first, then draws the players on top.

const GRASS := [Color("#28573f"), Color("#235039")]     ## mowed stripes
const OUTSIDE := Color("#16302a")
const BLUE := Color("#2d6485")
const OURS := Color("#8a4040")
const LINE := Color(1, 1, 1, 0.62)
const GOLD := Color("#f2c94c")

static var home := {}          ## whose field it is. Empty for the plain one with Xs and Os

## The color of an end zone. On a home field both are the home team's.
static func zone(yours: bool) -> Color:
	return home.color if home else (OURS if yours else BLUE)

## A team's name painted on the grass, spread out to fill the space.
static func lettering(on: CanvasItem, words: String, middle: Vector2, wide: float, tall: int) -> void:
	var font: Font = on.get_theme_default_font() if on is Control else on.font
	words = words.to_upper()
	var width := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x
	if words == "":
		return
	var px := tall if width <= wide else int(tall * wide / width)
	width = minf(width, wide)
	var gap := clampf((wide - width) / maxf(words.length() - 1, 1), 0, px * 0.45)
	var x := middle.x - (width + gap * (words.length() - 1)) / 2
	for i in words.length():
		on.draw_string(font, Vector2(x, middle.y + px * 0.36), words[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(1, 1, 1, 0.5))
		x += font.get_string_size(words[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + gap

## The logo at midfield, faded into the grass so the players stand out on it. It faces the crowd along
## the sideline, so it lies on its side from up here.
static func emblem(on: CanvasItem, b: Dictionary, at: Vector2, r: float, turned := false) -> void:
	var edge := r * 1.04
	var look := Badge.picture("field %s %s %s" % [b.logo, b.color.to_html(), turned], edge, func(c: CanvasItem, mid: Vector2, _r: float): _emblem(c, b, mid, r, turned))
	on.draw_texture_rect(look, Rect2(at - Vector2(edge, edge), Vector2(edge, edge) * 2), false)

static func _emblem(on: CanvasItem, b: Dictionary, at: Vector2, r: float, turned: bool) -> void:
	var base: Color = GRASS[0].lerp(b.color, 0.75)
	on.draw_circle(at, r, base)
	on.draw_arc(at, r, 0, TAU, 64, base.lerp(Color.WHITE, 0.4), r * 0.055, true)
	on.draw_set_transform(at, -PI / 2 if turned else PI / 2)
	Badge.logo(on, b.logo, Vector2.ZERO, r * 0.7, base.lerp(Color.WHITE, 0.42), base)
	on.draw_set_transform(Vector2.ZERO)

static var grain: ImageTexture
static var shade: GradientTexture2D

static func _make() -> void:
	# Soft speckles, so the grass is not one flat color.
	var noise := RandomNumberGenerator.new()
	noise.seed = 7
	var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	for y in 256:
		for x in 256:
			var v := noise.randf()
			img.set_pixel(x, y, Color(1, 1, 1, v * 0.05) if noise.randf() < 0.5 else Color(0, 0, 0, v * 0.09))
	grain = ImageTexture.create_from_image(img)
	# Darker toward the corners, like stadium lights on the middle.
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0))
	g.set_color(1, Color(0, 0, 0, 0.42))
	g.set_offset(0, 0.45)
	shade = GradientTexture2D.new()
	shade.gradient = g
	shade.fill = GradientTexture2D.FILL_RADIAL
	shade.fill_from = Vector2(0.5, 0.5)
	shade.fill_to = Vector2(1.08, 0.5)
	shade.width = 256
	shade.height = 144

static func paint(f: Field) -> void:
	if grain == null:
		_make()
	var view := Field.VIEW
	f.draw_rect(Rect2(Vector2.ZERO, view), OUTSIDE)
	var low := int(floor((f.cam - 24) / 5.0)) * 5
	for y in range(maxi(low, 0), mini(low + 55, 100), 5):
		f._band(y, y + 5, GRASS[(y / 5) % 2])
	_end_zone(f, 100, 110, zone(f.flip), "O" if f.flip else "X")
	_end_zone(f, -10, 0, zone(not f.flip), "X" if f.flip else "O")
	var scroll := fposmod(f.cam * Field.PX * (-1 if f.flip else 1), 256.0)
	f.draw_texture_rect_region(grain, Rect2(Vector2.ZERO, view), Rect2(Vector2(0, -scroll), view))
	_sidelines(f)
	_midfield(f)
	_lines(f, low)
	f.draw_texture_rect(shade, Rect2(Vector2.ZERO, view), false)
	_posts(f)

static func _end_zone(f: Field, from: float, to: float, c: Color, letter: String) -> void:
	if absf((from + to) / 2 - f.cam) > 27:
		return
	f._band(from, to, c)
	for i in 14:   # slanted stripes
		var x := i * 4.0
		var pts := PackedVector2Array()
		for p in [Vector2(x, from), Vector2(x + 2, from), Vector2(x + 6, to), Vector2(x + 4, to)]:
			pts.append(f.to_screen(Vector2(clampf(p.x, 0, Field.WIDTH), p.y)))
		if x + 2 < Field.WIDTH:
			f.draw_colored_polygon(pts, Color(1, 1, 1, 0.05))
	if home:
		lettering(f, home.name, f.to_screen(Vector2(Field.MID, (from + to) / 2)), 860, 118)
		return
	for i in 5:
		var s := f.to_screen(Vector2(Field.MID + (i - 2) * 9.0, (from + to) / 2))
		if letter == "O":
			f.draw_arc(s, 40, 0, TAU, 48, Color(1, 1, 1, 0.3), 13, true)
		else:
			for d in [Vector2(34, 38), Vector2(34, -38)]:
				f.draw_line(s - d, s + d, Color(1, 1, 1, 0.3), 14, true)

static func _sidelines(f: Field) -> void:
	for side in [-1.0, 1.0]:
		var x := 0.0 if side < 0 else Field.WIDTH
		var a := f.to_screen(Vector2(x + side * 0.28, f.cam + 40)).clamp(Vector2(0, -9), Vector2(1280, 729))
		var b := f.to_screen(Vector2(x + side * 0.28, f.cam - 40)).clamp(Vector2(0, -9), Vector2(1280, 729))
		var top := f.to_screen(Vector2(x + side * 0.28, 110.5)).y
		var end := f.to_screen(Vector2(x + side * 0.28, -10.5)).y
		var hi := maxf(minf(top, end), -9)
		var lo := minf(maxf(top, end), 729)
		f.draw_line(Vector2(a.x, hi), Vector2(b.x, lo), Color(1, 1, 1, 0.8), 10)
		# The dashed line the bench has to stay behind.
		var out := f.to_screen(Vector2(x + side * 2.4, 0)).x
		for y in range(maxi(0, int(f.cam) - 22), mini(100, int(f.cam) + 23)):
			if y % 2 == 0:
				var s := f.to_screen(Vector2(0, y)).y
				f.draw_line(Vector2(out, s), Vector2(out, s - 16), Color(1, 1, 1, 0.13), 3)
		# Both benches, watching.
		for i in 24:
			var y := 26.0 + i * 2.1
			if absf(y - f.cam) > 22:
				continue
			var s := f.to_screen(Vector2(x + side * (4.3 + 1.2 * ((i * 7) % 3)), y + ((i * 5) % 4) * 0.2))
			var os: bool = side < 0
			if f.flip:
				os = not os
			if os:
				f.draw_arc(s, 7, 0, TAU, 18, Color(1, 1, 1, 0.15), 2.5, true)
			else:
				f.draw_line(s - Vector2(6, 6), s + Vector2(6, 6), Color(1, 0.55, 0.48, 0.2), 3, true)
				f.draw_line(s + Vector2(-6, 6), s + Vector2(6, -6), Color(1, 0.55, 0.48, 0.2), 3, true)

static func _midfield(f: Field) -> void:
	if absf(f.cam - 50) > 27:
		return
	var s := f.to_screen(Vector2(Field.MID, 50))
	if home:
		emblem(f, home, s, 92, f.flip)
		return
	f.draw_circle(s, 74, Color(1, 1, 1, 0.045))
	f.draw_arc(s, 74, 0, TAU, 64, Color(1, 1, 1, 0.16), 4, true)
	for d in [Vector2(20, 20), Vector2(20, -20)]:
		f.draw_line(s + Vector2(-24, 0) - d, s + Vector2(-24, 0) + d, Color(1, 0.6, 0.53, 0.26), 9, true)
	f.draw_arc(s + Vector2(26, 0), 22, 0, TAU, 40, Color(1, 1, 1, 0.24), 8, true)

static func _lines(f: Field, low: int) -> void:
	var left := Field.EDGE
	var right := Field.VIEW.x - Field.EDGE
	for y in range(maxi(low, 0), mini(low + 55, 101)):
		var s := f.to_screen(Vector2(0, y)).y
		if s < -30 or s > Field.VIEW.y + 30:
			continue
		if y % 5 == 0:
			f.draw_line(Vector2(left, s), Vector2(right, s), LINE if y % 10 == 0 else Color(LINE, 0.4), 6.0 if y % 100 == 0 else 2.0)
		else:
			for x in [0.6, 20.0, 33.3, Field.WIDTH - 0.6]:
				var at := f.to_screen(Vector2(x, y))
				f.draw_line(at - Vector2(5, 0), at + Vector2(5, 0), Color(LINE, 0.4), 2)
		if y % 10 == 0 and y % 100 != 0:
			_number(f, y, left + 92)
			_number(f, y, right - 92)
	for y in [0.0, 100.0, -10.0, 110.0]:
		for x in [-0.28, Field.WIDTH + 0.28]:
			var at := f.to_screen(Vector2(x, y))
			f.draw_rect(Rect2(at - Vector2(5, 5), Vector2(10, 10)), Color("#ff8c42"))

## Yard numbers sit on the line, with an arrow toward the closer end zone.
static func _number(f: Field, y: int, x: float) -> void:
	var s := f.to_screen(Vector2(0, y)).y
	var c := Color(1, 1, 1, 0.42)
	var text := str(mini(y, 100 - y))
	f.draw_string(f.font, Vector2(x - 40, s - 8), text, HORIZONTAL_ALIGNMENT_CENTER, 80, 34, c)
	if y != 50:
		var up := (y > 50) != f.flip
		var at := Vector2(x + 34, s - 20)
		var d := -8.0 if up else 8.0
		f.draw_colored_polygon(PackedVector2Array([at + Vector2(0, d), at + Vector2(-6, -d * 0.4), at + Vector2(6, -d * 0.4)]), c)

static func _posts(f: Field) -> void:
	for y in [110.0, -10.0]:
		if absf(y - f.cam) > 27:
			continue
		var a := f.to_screen(Vector2(Field.MID - Field.POST, y))
		var b := f.to_screen(Vector2(Field.MID + Field.POST, y))
		var c := GOLD.lerp(f.word_color, f.post_glow if y > 0 else 0.0)
		var low := Vector2(0, 7)
		f.draw_line(a + low, b + low, Color(0, 0, 0, 0.3), 5)
		f.draw_line((a + b) / 2, (a + b) / 2 + Vector2(0, 14), c.darkened(0.25), 7)
		f.draw_line(a, b, c, 5)
		for p in [a, b]:
			f.draw_line(p + Vector2(8, 3), p + Vector2(22, -26), Color(0, 0, 0, 0.18), 4)
			f.draw_line(p, p - Vector2(0, 40), c, 5)
			f.draw_circle(p - Vector2(0, 40), 3.5, c.lightened(0.3))
			f.draw_circle(p, 5, c)
