class_name KickView
## Everything drawn on screen for a kick: the view from behind the kicker on field goals,
## the small field that shows where punts and kickoffs come down, and the power bar.

const GOLD := Color("#ffd166")
const GREEN := Color("#7be07b")
const RED := Color("#ff6b5e")
const PANEL := Rect2(410, 58, 460, 270)
const LENS := 900.0             ## how strongly things shrink with distance
const HORIZON := 196.0          ## where the ground meets the sky in the panel
const EYES := 2.0               ## height we look from, in yards
const MAP := Rect2(16, 150, 128, 288)

static func paint(f: Field) -> void:
	if f.kick == "goal":
		_from_behind(f)
	elif f.stage != Field.RETURN and f.state != Field.IDLE:
		_map(f)
		if f.user_kicks and f.state == Field.SET and f.meter < 3 and f.strike_time <= 0:   # gone once the spot and power are set
			_downfield(f)
	if f.state == Field.SET and f.user_kicks:
		if f.kick != "goal":
			_aim_line(f)
		_power(f)
	elif f.user_kicks and f.strike_time > 0:
		_power(f)

static func _box(f: Field, r: Rect2, c: Color) -> void:
	var b := StyleBoxFlat.new()
	b.bg_color = c
	b.border_color = Color(1, 1, 1, 0.28)
	b.set_border_width_all(2)
	b.set_corner_radius_all(10)
	f.draw_style_box(b, r)

# ------------------------------------------------------------------ field goals

## A point in the panel. across and up are in yards, away is the distance from the kicker.
static func _see(across: float, up: float, away: float) -> Vector2:
	var k := LENS / maxf(away, 5.0)
	return Vector2(PANEL.get_center().x + across * k, PANEL.position.y + HORIZON - (up - EYES) * k)

## The highest point the target can float to and still be in the window.
static func highest(away: float) -> float:
	return minf(EYES + (HORIZON - 22) / (LENS / away), 11.0)

static func _from_behind(f: Field) -> void:
	_box(f, PANEL.grow(4), Color("#0d1c18"))
	var inside := PANEL
	var far := 110 - f.kick_spot.y
	var ground := PANEL.position.y + HORIZON
	_stadium(f, inside, ground)
	_grass(f, inside, far)
	_posts(f, inside, far)
	# Aiming.
	var x := PANEL.get_center().x + tan(deg_to_rad(Field.AIM.goal) * f.aim) * LENS
	x = clampf(x, inside.position.x + 14, inside.end.x - 14)
	if f.state == Field.SET and f.user_kicks:
		var y := _see(0, f.loft, far).y
		var c2 := GOLD if f.meter == 1 else Color.WHITE
		for i in 12:   # dotted line up from the ball
			var t := i / 12.0
			f.draw_circle(Vector2(lerpf(PANEL.get_center().x, x, t), lerpf(inside.end.y - 16, y, t)), 2.2, Color(c2, 0.25 + 0.4 * t))
		f.draw_arc(Vector2(x, y), 14, 0, TAU, 30, c2, 3, true)
		for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			f.draw_line(Vector2(x, y) + d * 9, Vector2(x, y) + d * 21, c2, 2.5, true)
	_ball_from_behind(f, far)
	_wind(f, Vector2(inside.end.x - 74, inside.position.y + 28))
	f.draw_string(f.font, inside.position + Vector2(14, 28), "%d yards" % roundi(far), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color.WHITE)

const SKY_TOP := Color("#0d1b2c")
const SKY_LOW := Color("#4a5f7d")
const SHIRTS := [Color("#d9e2e8"), Color("#8fa5b5"), Color("#e8907c"), Color("#6f8496"), Color("#f0cf86"), Color("#7fa6c9")]

## Dusk sky, two decks of fans, and the lights.
static func _stadium(f: Field, r: Rect2, ground: float) -> void:
	f.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), Vector2(r.end.x, ground), Vector2(r.position.x, ground)]),
		PackedColorArray([SKY_TOP, SKY_TOP, SKY_LOW, SKY_LOW]))
	var mid := r.get_center().x
	for s in [-1.0, 1.0]:   # light towers
		var x: float = mid + s * 186
		var top := r.position.y + 62
		for k in 5:
			f.draw_circle(Vector2(x, top), 46 - k * 8, Color(1, 0.96, 0.82, 0.035 + k * 0.012))
		f.draw_line(Vector2(x, top + 8), Vector2(x, ground - 50), Color("#1a2733"), 4)
		f.draw_rect(Rect2(x - 21, top - 9, 42, 18), Color("#1a2733"))
		for a in 4:
			for b in 2:
				f.draw_circle(Vector2(x - 15 + a * 10, top - 4 + b * 8), 2.9, Color("#fff6dc"))
	# The stands curve up at the sides.
	var time := f.clock + f.after
	var joy: float = f.post_glow if f.word in ["Good", "In off the post"] else 0.0
	for deck in 2:
		var low := ground - 6 - deck * 27
		var rows := 4
		var pts := PackedVector2Array()
		for i in 13:
			var x := r.position.x + r.size.x * i / 12.0
			pts.append(Vector2(x, low - 25 - _curve(x - mid)))
		pts.append(Vector2(r.end.x, low + 4))
		pts.append(Vector2(r.position.x, low + 4))
		f.draw_colored_polygon(pts, Color("#16232d") if deck else Color("#1c2c37"))
		for row in rows:
			for i in 66:
				var n := (i * 37 + row * 101 + deck * 53) % 97
				if n % 9 == 0:   # an empty seat
					continue
				var x := r.position.x + 5 + i * 6.9 + (n % 4)
				var jump := absf(sin(time * 9 + n)) * 3.5 * joy
				var y := low - 3 - row * 5.6 - _curve(x - mid) * (row + 1) / rows - jump
				f.draw_rect(Rect2(x - 1.6, y - 1.6, 3.2, 3.6), Color(SHIRTS[n % SHIRTS.size()], 0.34 + 0.1 * joy + (n % 3) * 0.06))
				if joy > 0 and (n + int(time * 14)) % 61 == 0:
					f.draw_circle(Vector2(x, y), 3.2, Color(1, 1, 1, 0.9))   # a camera flash
	f.draw_rect(Rect2(r.position.x, ground - 8, r.size.x, 9), Color("#0f1a21"))   # the wall
	f.draw_line(Vector2(r.position.x, ground - 8), Vector2(r.end.x, ground - 8), Color(1, 1, 1, 0.22), 1.5)

static func _curve(x: float) -> float:
	return pow(absf(x) / 230.0, 2) * 9

## Mowed strips, yard lines with hash marks, and a painted end zone.
static func _grass(f: Field, r: Rect2, far: float) -> void:
	f.draw_rect(Rect2(r.position.x, _see(0, 0, far + 6).y - 14, r.size.x, 15), Turf.OUTSIDE)
	f.draw_rect(Rect2(r.position.x, r.position.y + HORIZON, r.size.x, r.size.y - HORIZON), Turf.OUTSIDE)
	var d := far
	var strip := 0
	while d > 9:
		var top := _see(0, 0, d).y
		var next := d - (10.0 if strip == 0 else 5.0)
		var low := minf(_see(0, 0, maxf(next, 5)).y, r.end.y)
		if top < r.end.y:
			f.draw_rect(Rect2(r.position.x, top, r.size.x, low - top), Turf.theirs if strip == 0 else Turf.GRASS[strip % 2].lightened(0.04))
			f.draw_line(Vector2(r.position.x, top), Vector2(r.end.x, top), Color(1, 1, 1, 0.8 if strip < 2 else 0.3), 2.5 if strip < 2 else 1.5)
			if strip > 1:
				for s in [-3.1, 3.1]:
					var at := _see(s, 0, d)
					f.draw_line(at, at + Vector2(s * 0.8, 6), Color(1, 1, 1, 0.5), 2)
		d = next
		strip += 1

## A padded base that bends forward, rounded uprights, and ribbons that show the wind.
static func _posts(f: Field, r: Rect2, far: float) -> void:
	var c := Turf.GOLD.lerp(f.word_color, f.post_glow)
	var thick := clampf(LENS / far * 0.22, 3, 8)
	var bar := Field.CROSSBAR
	var foot := _see(0, 0, far)
	var elbow := _see(0, bar, far)
	f.draw_set_transform(foot, 0, Vector2(1, 0.3))
	f.draw_circle(Vector2.ZERO, thick * 3, Color(0, 0, 0, 0.3))
	f.draw_set_transform(Vector2.ZERO)
	_pole(f, foot, elbow, c.darkened(0.22), thick * 1.3)
	var pad := foot.lerp(elbow, 0.55)
	f.draw_line(foot, pad, Color("#26405a"), thick * 2.5)
	f.draw_line(foot + Vector2(-thick * 0.6, 0), pad + Vector2(-thick * 0.6, 0), Color(1, 1, 1, 0.16), thick * 0.6)
	var ends := []
	for s in [-1, 1]:
		var top := _see(s * Field.POST, 11.5, far)
		top.y = maxf(top.y, r.position.y + 12)
		if f.post_glow > 0:
			f.draw_line(_see(s * Field.POST, bar, far), top, Color(c, 0.2 * f.post_glow), thick * 4)
		_pole(f, _see(s * Field.POST, bar - 0.1, far), top, c, thick)
		ends.append(top)
	if f.post_glow > 0:
		f.draw_line(_see(-Field.POST, bar, far), _see(Field.POST, bar, far), Color(c, 0.2 * f.post_glow), thick * 4)
	_pole(f, _see(-Field.POST, bar, far) - Vector2(thick / 2, 0), _see(Field.POST, bar, far) + Vector2(thick / 2, 0), c, thick)
	var blow := f.wind.x * 1.3
	for top in ends:
		var pts := PackedVector2Array()
		for i in 7:
			var t := i / 6.0
			pts.append(top + Vector2(blow * t, 15 * t * (1 - minf(absf(f.wind.x) / 22, 0.6)) + sin(Time.get_ticks_msec() * 0.009 - t * 5) * 2.2 * t))
		f.draw_polyline(pts, Color("#ff7a4d"), 3, true)

## A round pole: a shaded line with a bright streak on it.
static func _pole(f: Field, a: Vector2, b: Vector2, c: Color, thick: float) -> void:
	var side := (b - a).normalized().orthogonal() * thick * 0.22
	if side.x + side.y > 0:
		side = -side
	f.draw_line(a, b, c.darkened(0.28), thick, true)
	f.draw_line(a + side * 0.5, b + side * 0.5, c, thick * 0.62, true)
	f.draw_line(a + side, b + side, c.lightened(0.45), thick * 0.2, true)

## The ruling, on a banner at the bottom of the window.
static func verdict(f: Field) -> void:
	var fade := clampf(f.word_time * 3, 0, 1)
	var age := 1.8 - f.word_time
	var pop := 1.0 + 0.35 * maxf(0, 1 - age * 6)
	var wide := f.font.get_string_size(f.word, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	f.draw_set_transform(Vector2(PANEL.get_center().x, PANEL.end.y - 32), 0, Vector2.ONE * pop)
	var b := StyleBoxFlat.new()
	b.bg_color = Color(0.04, 0.09, 0.08, 0.88 * fade)
	b.border_color = Color(f.word_color, 0.8 * fade)
	b.set_border_width_all(2)
	b.set_corner_radius_all(21)
	f.draw_style_box(b, Rect2(-wide / 2 - 24, -21, wide + 48, 42))
	f.draw_string(f.font, Vector2(-wide / 2, 10), f.word, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(f.word_color, fade))
	f.draw_set_transform(Vector2.ZERO)

## An arrow for the wind, as the kicker feels it, and its speed.
static func _wind(f: Field, at: Vector2) -> void:
	if f.wind == Vector2.ZERO:
		return
	var way := Vector2(f.wind.x, -f.wind.y).normalized()
	var c := Color("#9fdcff")
	Field.arrow(f, at - way * 14, at + way * 15, c, 10)
	f.draw_line(at - way * 14, at + way * 8, c, 3.5, true)
	f.draw_string(f.font, at + Vector2(22, 6), "%d mph" % roundi(f.wind.length()), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)

static func _ball_from_behind(f: Field, far: float) -> void:
	var tee := Vector2(PANEL.get_center().x, PANEL.end.y - 14)
	if f.state == Field.SET or f.stage == Field.WAIT:
		if f.hitter == null:
			_ball(f, tee, 1.7, 0.0)
		return
	var reach := maxf(f.kick_far, 1.0)
	# How far along it is: 1 is the goal posts, or the ground if it falls short.
	var gone := (f.clock - f.kick_time + (f.after if f.state == Field.DEAD else 0.0)) / f.hang * reach
	if f.hitter or gone < 0:
		return
	var short := f.land.y < 110
	var gone_to := f._flown(minf(maxf(gone, 5.0), minf(reach, far)))
	var tilt := (gone_to.x - f.kick_spot.x) / maxf(gone_to.y - f.kick_spot.y, 1.0)   # bends with the wind
	var goal := minf(reach, far)
	var height := 0.0 if short else maxf(f.cross, 0.0)   # exactly what the officials see
	var end := _see(tilt * goal, height, goal)
	var u := gone / goal
	if u > 1 and (short or u > (1.7 if f.doink else 1.45)):
		return
	for i in range(9, 0, -1):   # a soft streak behind it
		var b := u - i * 0.022
		if b > 0:
			var p := _path(f, b, tee, end, goal, tilt, short)
			if PANEL.has_point(p):
				f.draw_circle(p, _size(b) * (6.5 - i * 0.5), Color(1, 0.93, 0.8, 0.15 - i * 0.013))
	var at := _path(f, u, tee, end, goal, tilt, short)
	if PANEL.has_point(at):
		_ball(f, at, _size(u), gone * 0.9)

static func _size(u: float) -> float:
	return lerpf(1.7, 0.62, clampf(u, 0, 1)) * (1.0 - 0.5 * clampf(u - 1, 0, 1))

## Where the ball is in the window. u is 1 at the posts.
static func _path(f: Field, u: float, tee: Vector2, end: Vector2, goal: float, tilt: float, short: bool) -> Vector2:
	if u <= 1:
		return tee.lerp(end, 1 - pow(1 - u, 1.8)) - Vector2(0, sin(u * PI) * (95 if short else 46))
	# Past the posts, dropping away. Or off one of them.
	var more := (u - 1) * 60
	if f.doink:
		return end + Vector2(signf(tilt) * (-1 if f.word.begins_with("In") else 1) * more * 1.6, more * 1.5)
	return end + Vector2(tilt * more, more * 0.12)

static func _ball(f: Field, at: Vector2, grow: float, spin: float) -> void:
	f.draw_set_transform(at, spin, Vector2.ONE * grow)
	var pts := PackedVector2Array()
	var lit := PackedVector2Array()
	for i in 24:   # pointed at both ends
		var a := i * TAU / 24
		var p := Vector2(sin(a) * absf(sin(a)) * 0.35 + sin(a) * 0.65, -cos(a))
		pts.append(p * Vector2(6, 9.5))
		lit.append(p * Vector2(3.6, 7) + Vector2(-1.3, -0.6))
	f.draw_colored_polygon(pts, Color("#8f4a20"))
	f.draw_colored_polygon(lit, Color("#bb6a34"))
	for y in [-5.8, 5.8]:
		f.draw_line(Vector2(-3.2, y), Vector2(3.2, y), Color(1, 1, 1, 0.9), 1.3)
	f.draw_line(Vector2(0, -3.2), Vector2(0, 3.2), Color.WHITE, 1.1)
	for y in [-2, 0, 2]:
		f.draw_line(Vector2(-1.5, y), Vector2(1.5, y), Color.WHITE, 0.9)
	f.draw_set_transform(Vector2.ZERO)

# ------------------------------------------------------------------ punts and kickoffs

static func _spot(f: Field, p: Vector2) -> Vector2:
	if f.flip:
		p = Vector2(Field.WIDTH - p.x, 100 - p.y)
	return Vector2(MAP.position.x + p.x / Field.WIDTH * MAP.size.x, MAP.end.y - (p.y + 10) / 120.0 * MAP.size.y)

static func _map(f: Field) -> void:
	_box(f, MAP.grow(5), Color("#0d1c18"))
	if f.wind != Vector2.ZERO:
		_box(f, Rect2(MAP.position.x - 5, MAP.end.y + 14, MAP.size.x + 10, 42), Color("#0d1c18"))
		_wind(f, Vector2(MAP.position.x + 40, MAP.end.y + 35))
	var tall := MAP.size.y / 12.0
	for i in 12:
		var c: Color = Turf.GRASS[i % 2]
		if i == 0:
			c = Turf.OURS
		elif i == 11:
			c = Turf.theirs
		f.draw_rect(Rect2(MAP.position.x, MAP.position.y + (11 - i) * tall, MAP.size.x, tall + 0.5), c)
	for y in range(0, 101, 10):
		var s := MAP.end.y - (y + 10) / 120.0 * MAP.size.y
		f.draw_line(Vector2(MAP.position.x, s), Vector2(MAP.end.x, s), Color(1, 1, 1, 0.5 if y in [0, 50, 100] else 0.2), 1.5)
	for g in f.guys:
		f.draw_circle(_spot(f, g.pos), 2.2, Color(1, 1, 1, 0.75) if g.off != f.swapped else Color(1, 0.54, 0.47, 0.85))
	if f.user:
		f.draw_arc(_spot(f, f.user.pos), 5, 0, TAU, 16, GOLD, 1.5, true)
	if f.state == Field.SET:
		if not f.user_kicks:
			return
		var start := _spot(f, f.kick_spot)
		var to := _spot(f, f._down_at(f.mark_far, f.kick_bend()))
		f.draw_line(start, to, Color(1, 1, 1, 0.5), 2, true)
		_target(f, to, 6)
		if f.meter >= 2:
			f.draw_circle(_spot(f, f.landing(f.power)), 3.5, Color.WHITE)
	elif f.stage == Field.FLIGHT or f.stage == Field.LOOSE:
		if f.stage == Field.FLIGHT:
			_target(f, _spot(f, f.land), 6)
		f.draw_circle(_spot(f, f.ball), 4, Color("#e08a4a"))

const WIDE_LENS := 420.0        ## the same for looking downfield, from higher up
const TALL := 16.0
const FAR_LINE := 44.0          ## how far down the window the horizon is

## A point downfield as seen from above and behind the kicker.
static func _look(across: float, up: float, away: float) -> Vector2:
	var k := WIDE_LENS / maxf(away, 6.0)
	return Vector2(PANEL.get_center().x + across * k, PANEL.position.y + FAR_LINE + (TALL - up) * k)

## The view for punts and kickoffs: the field ahead, everyone on it, and where you are aiming.
static func _downfield(f: Field) -> void:
	_box(f, PANEL.grow(4), Color("#0d1c18"))
	var r := PANEL
	var back := f.kick_spot.y + 10     # the far edge of the end zone
	var half := Field.WIDTH / 2
	var edge := half * WIDE_LENS / (r.size.x / 2)     # closer than this, the field fills the window
	var stands := _look(0, 0, back).y
	for i in 5:
		var h := (stands - r.position.y) / 5
		f.draw_rect(Rect2(r.position.x, r.position.y + i * h, r.size.x, h + 1), Color("#14283a").lerp(Color("#35506a"), i / 5.0))
	f.draw_rect(Rect2(r.position.x, stands - 26, r.size.x, 27), Color("#1b2a33"))
	for i in 150:
		f.draw_circle(Vector2(r.position.x + 5 + (i * 73) % 450, stands - 23 + (i * 37) % 21), 1.5, Color(1, 1, 1, 0.16) if i % 3 else Color(1, 0.6, 0.5, 0.28))
	f.draw_rect(Rect2(r.position.x, stands, r.size.x, r.end.y - stands), Turf.OUTSIDE.lightened(0.04))
	# Ten-yard strips of grass, and the end zone.
	for y in range(-10, int(f.kick_spot.y), 10):
		var a := f.kick_spot.y - y - 10
		var b := f.kick_spot.y - y
		var low := minf(_look(0, 0, maxf(a, 6)).y, r.end.y)
		var top := _look(0, 0, b).y
		if top >= r.end.y:
			continue
		var c: Color = Turf.theirs if y < 0 else Turf.GRASS[(y / 10) % 2]
		var pts := PackedVector2Array([_look(-half, 0, b), _look(half, 0, b)])
		if b > edge and a < edge:
			pts.append(Vector2(r.end.x, _look(0, 0, edge).y))
		pts.append(Vector2(minf(_look(half, 0, maxf(a, 6)).x, r.end.x), low))
		pts.append(Vector2(maxf(_look(-half, 0, maxf(a, 6)).x, r.position.x), low))
		if b > edge and a < edge:
			pts.append(Vector2(r.position.x, _look(0, 0, edge).y))
		for i in pts.size():
			pts[i].x = clampf(pts[i].x, r.position.x, r.end.x)
		f.draw_colored_polygon(pts, c)
		var left := maxf(_look(-half, 0, b).x, r.position.x)
		var right := minf(_look(half, 0, b).x, r.end.x)
		f.draw_line(Vector2(left, top), Vector2(right, top), Color(1, 1, 1, 0.8 if y in [-10, 0] else 0.35), 3.0 if y == 0 else 1.5)
		if y > 0:
			var px := clampi(roundi(WIDE_LENS / b * 2.6), 9, 26)
			for s in [-15.0, 15.0]:
				var at := _look(s, 0, b)
				if absf(at.x - r.get_center().x) < r.size.x / 2 - 20 and top > r.position.y + 20:
					f.draw_string(f.font, at + Vector2(-20, -2), str(mini(y, 100 - y)), HORIZONTAL_ALIGNMENT_CENTER, 40, px, Color(1, 1, 1, 0.55))
	for s in [-1.0, 1.0]:
		f.draw_line(_look(s * half, 0, back), _look(s * half, 0, edge), Color(1, 1, 1, 0.85), 2.5, true)
		f.draw_line(_look(s * Field.POST, 3.33, back), _look(s * Field.POST, 12, back), Turf.GOLD, 2)
	f.draw_line(_look(-Field.POST, 3.33, back), _look(Field.POST, 3.33, back), Turf.GOLD, 2)
	f.draw_line(_look(0, 0, back), _look(0, 3.33, back), Turf.GOLD, 2)
	for g in f.guys:
		var away := f.kick_spot.y - g.pos.y
		var at := _look(f.kick_spot.x - g.pos.x, 0, away)
		if away < 12 or not r.grow(-8).has_point(at):
			continue
		var size := clampf(WIDE_LENS / away * 0.75, 3, 9)
		if g.off != f.swapped:
			f.draw_arc(at, size, 0, TAU, 18, Color.WHITE, 2, true)
		else:
			for d in [Vector2(1, 1), Vector2(1, -1)]:
				f.draw_line(at - d * size * 0.8, at + d * size * 0.8, Color("#ff8a7a"), 2, true)
	# The target lies flat on the grass.
	var turn := f.kick_bend() if f.state == Field.SET else f.kick_dir
	if f.state == Field.SET:
		var spot := _look(sin(turn) * f.mark_far, 0, cos(turn) * f.mark_far)
		var c := GOLD if f.meter == 1 else Color.WHITE
		f.draw_set_transform(spot, 0, Vector2(1, 0.5))
		f.draw_circle(Vector2.ZERO, 20, Color(c, 0.2))
		f.draw_arc(Vector2.ZERO, 20, 0, TAU, 32, c, 4, true)
		f.draw_arc(Vector2.ZERO, 8, 0, TAU, 20, c, 3, true)
		f.draw_set_transform(Vector2.ZERO)
		for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 0.55), Vector2(0, -0.55)]:
			f.draw_line(spot + d * 14, spot + d * 32, c, 2.5, true)
		f.draw_string(f.font, r.position + Vector2(14, 28), "%d yards" % roundi(f.mark_far), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color.WHITE)
	_ball(f, Vector2(r.get_center().x, r.end.y - 14), 1.7, 0.0)
	_wind(f, Vector2(r.end.x - 74, r.position.y + 28))

static func _target(f: Field, at: Vector2, r: float) -> void:
	at = at.clamp(MAP.position, MAP.end)
	f.draw_arc(at, r, 0, TAU, 20, GOLD, 2, true)
	f.draw_line(at - Vector2(r + 3, 0), at + Vector2(r + 3, 0), GOLD, 1.5)
	f.draw_line(at - Vector2(0, r + 3), at + Vector2(0, r + 3), GOLD, 1.5)

static func _aim_line(f: Field) -> void:
	var from := f.to_screen(f.kick_spot)
	var turn := deg_to_rad(Field.AIM[f.kick]) * f.aim
	var c := GOLD if f.meter == 1 else Color.WHITE
	for i in range(2, 11):
		f.draw_circle(from + Vector2(0, -i * 17).rotated(turn), 3.2, Color(c, 0.35 + i * 0.06))
	var tip := from + Vector2(0, -204).rotated(turn)
	Field.arrow(f, from, tip, c, 16)

# ------------------------------------------------------------------ power

static func _power(f: Field) -> void:
	var bar := Rect2(400, 662, 480, 28)
	_box(f, bar.grow(6), Color("#0d1c18"))
	f.draw_rect(bar, Color(1, 1, 1, 0.07))
	_zone(f, bar, Field.TOO_HARD, 1, RED)
	if f.kick == "goal":
		var need := f.power_needed()
		if need < Field.TOO_HARD:
			_zone(f, bar, need, Field.TOO_HARD, GREEN)
		elif need < 1:   # only a big swing gets there
			_line(f, bar, need, GREEN)
	else:
		var want := f.power_for(f.mark_far)
		_zone(f, bar, maxf(want - 0.045, 0), minf(want + 0.045, 1), GREEN)
		_line(f, bar, want, GOLD)
		if f.kick == "punt" and f.power_to_end_zone() < 1:
			_line(f, bar, f.power_to_end_zone(), Color("#ff9d3c"))
	var top: float = f.power
	if f.meter >= 2 or f.state != Field.SET:
		var steps := 30
		for i in steps:
			var a := i / float(steps)
			if a < top:
				f.draw_rect(Rect2(bar.position.x + bar.size.x * a, bar.position.y + 5, bar.size.x * minf(1.0 / steps, top - a) - 2, bar.size.y - 10), Color(Color("#fff0c4").lerp(Color("#ff9d3c"), a), 1.0 if f.meter == 2 else 0.45))
	# The line to hit on the way back.
	_zone(f, bar, Field.STRIKE - 0.03, Field.STRIKE + 0.03, Color.WHITE)
	_line(f, bar, Field.STRIKE, Color.WHITE)
	if f.meter == 2:
		_marker(f, bar, top)
	elif f.meter == 3:
		_marker(f, bar, f.marker)
	elif f.strike_time > 0:
		_marker(f, bar, clampf(Field.STRIKE - f.strike / Field.POWER_TIME, 0, 1))
		var off := absf(f.strike)
		var word := "Perfect" if off <= Field.PERFECT else ("Early" if f.strike < 0 else "Late")
		f.draw_string(f.font, Vector2(bar.position.x - 110, bar.end.y - 7), word, HORIZONTAL_ALIGNMENT_RIGHT, 92, 20, GREEN if off <= 0.03 else (GOLD if off <= 0.07 else RED))
	if f.meter >= 2:
		f.draw_string(f.font, Vector2(bar.end.x + 18, bar.end.y - 7), "%d yds" % roundi(f.kick_yards(f.power)), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)

static func _marker(f: Field, bar: Rect2, at: float) -> void:
	var x := bar.position.x + bar.size.x * at
	f.draw_line(Vector2(x, bar.position.y - 8), Vector2(x, bar.end.y + 8), Color("#10201a"), 8)
	f.draw_line(Vector2(x, bar.position.y - 7), Vector2(x, bar.end.y + 7), GOLD, 4)

static func _line(f: Field, bar: Rect2, at: float, c: Color) -> void:
	var x := bar.position.x + bar.size.x * at
	f.draw_line(Vector2(x, bar.position.y - 4), Vector2(x, bar.end.y + 4), c, 3)

static func _zone(f: Field, bar: Rect2, from: float, to: float, c: Color) -> void:
	f.draw_rect(Rect2(bar.position.x + bar.size.x * from, bar.position.y, bar.size.x * (to - from), bar.size.y), Color(c, 0.36))
