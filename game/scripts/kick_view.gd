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
		if f.user_kicks and (f.state == Field.SET or f.stage == Field.WAIT or (f.stage == Field.FLIGHT and f.state == Field.LIVE and f.clock < f.kick_time + f.hang * 0.8)):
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
	# Evening sky, a crowd, and the grass.
	for i in 8:
		var h := HORIZON / 8
		f.draw_rect(Rect2(inside.position.x, inside.position.y + i * h, inside.size.x, h + 1), Color("#14283a").lerp(Color("#35506a"), i / 8.0))
	f.draw_rect(Rect2(inside.position.x, ground - 34, inside.size.x, 36), Color("#1b2a33"))
	for i in 180:
		var at := Vector2(inside.position.x + 5 + (i * 73) % 450, ground - 31 + (i * 37) % 28)
		f.draw_circle(at, 1.6, Color(1, 1, 1, 0.16) if i % 3 else Color(1, 0.6, 0.5, 0.28))
	f.draw_rect(Rect2(inside.position.x, ground, inside.size.x, inside.end.y - ground), Turf.GRASS[0])
	for d in range(12, int(far) + 12, 5):
		var y := _see(0, 0, d).y
		if y < inside.end.y:
			f.draw_line(Vector2(inside.position.x, y), Vector2(inside.end.x, y), Color(1, 1, 1, 0.16 if d < far else 0.0), 1.5)
	# The posts.
	var c := Turf.GOLD.lerp(f.word_color, f.post_glow)
	var thick := clampf(LENS / far * 0.22, 3, 8)
	var bar := Field.CROSSBAR
	f.draw_line(_see(0, 0, far), _see(0, bar, far), c.darkened(0.2), thick * 1.3)
	f.draw_line(_see(-Field.POST, bar, far), _see(Field.POST, bar, far), c, thick)
	for s in [-1, 1]:
		var top := _see(s * Field.POST, 11.5, far)
		top.y = maxf(top.y, inside.position.y + 6)
		f.draw_line(_see(s * Field.POST, bar - 0.1, far), top, c, thick)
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
	var at: Vector2
	if u <= 1:
		at = tee.lerp(end, 1 - pow(1 - u, 1.8)) - Vector2(0, sin(u * PI) * (95 if short else 46))
	else:   # past the posts, dropping away. Or off one of them.
		var more := (u - 1) * 60
		var side := signf(tilt) * (-1 if f.word.begins_with("In") else 1) if f.doink else tilt
		at = end + (Vector2(side * more * 1.6, more * 1.5) if f.doink else Vector2(side * more, more * 0.12))
		if short or u > (1.7 if f.doink else 1.45):
			return
	if PANEL.has_point(at):
		_ball(f, at, lerpf(1.7, 0.62, clampf(u, 0, 1)) * (1.0 - 0.5 * clampf(u - 1, 0, 1)), gone * 0.9)

static func _ball(f: Field, at: Vector2, grow: float, spin: float) -> void:
	f.draw_set_transform(at, spin, Vector2(1, 1.5) * grow)
	f.draw_circle(Vector2.ZERO, 6, Color("#b8652f"))
	f.draw_line(Vector2(0, -3), Vector2(0, 3), Color.WHITE, 1.3)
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
	var tee := Vector2(r.get_center().x, r.end.y - 14)
	if f.state == Field.SET or f.stage == Field.WAIT:
		_ball(f, tee, 1.7, 0.0)
	else:
		var t := clampf((f.clock - f.kick_time) / f.hang, 0, 1)
		var p := f._flight(t)
		var away := f.kick_spot.y - p.y
		var side := f.kick_spot.x - p.x
		var at := _look(side, 4 * 15.0 * t * (1 - t), away).lerp(tee, clampf(1 - away / 14.0, 0, 1))
		var shade := _look(side, 0, away)
		if r.has_point(shade):
			f.draw_circle(shade, 4, Color(0, 0, 0, 0.4))
		at.y = maxf(at.y, r.position.y + 10)
		if r.has_point(at):
			_ball(f, at, lerpf(1.7, 0.7, t), t * 40)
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
