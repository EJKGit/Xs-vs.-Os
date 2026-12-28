class_name Badge
## A team's name, logo and color. Logos are simple shapes drawn in code, so they are sharp at any size.

const SAVE := "user://badge_v1.save"
const LONGEST := 12
const COLORS := [Color("#a03b3b"), Color("#b5652b"), Color("#a8862c"), Color("#3f7a45"), Color("#2f7f78"),
	Color("#2d6485"), Color("#3b4f9a"), Color("#6f519e"), Color("#a1487a"), Color("#4b525c")]
const LOGOS := ["star", "bolt", "crown", "shield", "anchor", "peaks", "bull", "fox", "picks", "heron", "owl", "fin", "bigfoot",
	"viper", "comet", "scorpion", "wolf", "gecko", "moose", "helmet", "flame"]

static var mine := {}        ## yours. Empty until you make one.

static func start() -> void:
	var f := FileAccess.open(SAVE, FileAccess.READ) if FileAccess.file_exists(SAVE) else null
	mine = check(f.get_var() if f else null)

static func keep(b: Dictionary) -> void:
	mine = check(b)
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_var(mine)

## A badge from a file or the other player, or nothing if it is not a good one.
static func check(b) -> Dictionary:
	if not b is Dictionary or not b.get("name") is String or not b.get("logo") in LOGOS or not b.get("color") is Color:
		return {}
	var name: String = b.name.strip_edges().left(LONGEST)
	return {"name": name, "logo": b.logo, "color": Color(b.color, 1)} if name != "" else {}

static func my_name() -> String:
	return mine.get("name", "You")

## The logo on a disc in the team's color.
static func disc(on: CanvasItem, b: Dictionary, at: Vector2, r: float) -> void:
	on.draw_circle(at, r, b.color)
	on.draw_arc(at, r, 0, TAU, 40, Color(1, 1, 1, 0.85), maxf(1.5, r * 0.07), true)
	logo(on, b.logo, at, r * 0.72, Color.WHITE, b.color.darkened(0.1))

## Draws a logo about 2r wide. c is its color and hole is what shows through it.
static func logo(on: CanvasItem, which: String, at: Vector2, r: float, c: Color, hole: Color) -> void:
	var pen := Pen.new(on, at, r, c, hole)
	match which:
		"star":
			var pts := []
			for k in 10:
				var p := Vector2(0, -0.95 if k % 2 == 0 else -0.4).rotated(k * PI / 5)
				pts.append(p + Vector2(0, 0.06))
			pen.shape(pts)
		"bolt":
			pen.shape([Vector2(0.18, -0.95), Vector2(-0.55, 0.12), Vector2(-0.06, 0.12), Vector2(-0.22, 0.95), Vector2(0.56, -0.2), Vector2(0.06, -0.2), Vector2(0.42, -0.95)])
		"crown":
			pen.both([Vector2(0, -0.6), Vector2(0.3, 0.02), Vector2(0.78, -0.42), Vector2(0.62, 0.42), Vector2(0, 0.42)])
			pen.both([Vector2(0, 0.52), Vector2(0.62, 0.52), Vector2(0.62, 0.7), Vector2(0, 0.7)])
			for x in [-0.78, 0.0, 0.78]:
				pen.dot(Vector2(x, -0.68 if x == 0 else -0.5), 0.12)
		"shield":
			pen.both([Vector2(0, -0.88), Vector2(0.36, -0.72), Vector2(0.72, -0.72), Vector2(0.7, 0.05), Vector2(0.45, 0.55), Vector2(0, 0.92)])
			pen.both([Vector2(0, -0.32), Vector2(0.48, 0.02), Vector2(0.44, 0.3), Vector2(0, -0.04)], true)
			pen.both([Vector2(0, 0.12), Vector2(0.38, 0.4), Vector2(0.26, 0.6), Vector2(0, 0.4)], true)
		"anchor":
			pen.ring(Vector2(0, -0.66), 0.17, 0.12)
			pen.line([Vector2(0, -0.5), Vector2(0, 0.78)], 0.17)
			pen.line([Vector2(-0.38, -0.26), Vector2(0.38, -0.26)], 0.15)
			pen.line([Vector2(-0.68, 0.2), Vector2(-0.58, 0.52), Vector2(-0.34, 0.72), Vector2(0, 0.8), Vector2(0.34, 0.72), Vector2(0.58, 0.52), Vector2(0.68, 0.2)], 0.16)
			pen.pair([Vector2(0.44, 0.3), Vector2(0.72, -0.02), Vector2(0.9, 0.36)])
		"peaks":
			pen.shape([Vector2(-0.95, 0.62), Vector2(-0.22, -0.72), Vector2(0.16, -0.05), Vector2(0.38, -0.34), Vector2(0.95, 0.62)])
			pen.shape([Vector2(-0.42, -0.36), Vector2(-0.28, -0.14), Vector2(-0.18, -0.28), Vector2(-0.05, -0.1), Vector2(-0.02, -0.36), Vector2(0.06, -0.22), Vector2(-0.02, 0.06), Vector2(-0.2, -0.06), Vector2(-0.34, 0.08), Vector2(-0.5, -0.2)], true)
		"bull":
			pen.both([Vector2(0, -0.34), Vector2(0.3, -0.36), Vector2(0.36, 0), Vector2(0.25, 0.42), Vector2(0.24, 0.72), Vector2(0.12, 0.84), Vector2(0, 0.84)])
			pen.pair([Vector2(0.26, -0.36), Vector2(0.52, -0.36), Vector2(0.7, -0.54), Vector2(0.72, -0.86), Vector2(0.92, -0.5), Vector2(0.76, -0.16), Vector2(0.52, -0.04), Vector2(0.34, -0.1)])
			pen.pair([Vector2(0.38, 0.0), Vector2(0.66, 0.02), Vector2(0.4, 0.2)])
			pen.pair([Vector2(0.1, 0.06), Vector2(0.27, -0.04), Vector2(0.24, 0.12)], true)
			pen.dots(Vector2(0.11, 0.66), 0.055, true)
		"fox":
			pen.both([Vector2(0, -0.22), Vector2(0.28, -0.34), Vector2(0.66, -0.88), Vector2(0.76, -0.1), Vector2(0.44, 0.34), Vector2(0, 0.88)])
			pen.pair([Vector2(0.44, -0.36), Vector2(0.6, -0.62), Vector2(0.63, -0.24)], true)
			pen.pair([Vector2(0.14, 0.1), Vector2(0.42, -0.06), Vector2(0.34, 0.14)], true)
			pen.dot(Vector2(0, 0.7), 0.1, true)
		"picks":
			for s in [-1.0, 1.0]:
				pen.line([Vector2(-0.6 * s, 0.8), Vector2(0.44 * s, -0.42)], 0.15)
				pen.line([Vector2(-0.1 * s, -0.82), Vector2(0.24 * s, -0.7), Vector2(0.5 * s, -0.48), Vector2(0.7 * s, -0.18), Vector2(0.8 * s, 0.18)], 0.17)
		"heron":
			pen.line([Vector2(0.0, 0.36), Vector2(0.1, 0.12), Vector2(-0.12, -0.14), Vector2(-0.14, -0.4), Vector2(0.04, -0.56)], 0.18)
			pen.dot(Vector2(0.06, -0.58), 0.19)
			pen.shape([Vector2(0.14, -0.72), Vector2(0.95, -0.42), Vector2(0.14, -0.44)])
			pen.line([Vector2(0, -0.7), Vector2(-0.5, -0.72)], 0.08)
			pen.shape([Vector2(0.14, 0.26), Vector2(0.12, 0.56), Vector2(-0.2, 0.68), Vector2(-0.9, 0.62), Vector2(-0.5, 0.34), Vector2(-0.1, 0.18)])
			pen.line([Vector2(-0.16, 0.6), Vector2(-0.16, 0.94)], 0.07)
			pen.line([Vector2(-0.34, 0.6), Vector2(-0.34, 0.94)], 0.07)
			pen.dot(Vector2(0.08, -0.6), 0.05, true)
		"owl":
			pen.both([Vector2(0, -0.5), Vector2(0.34, -0.6), Vector2(0.7, -0.88), Vector2(0.74, -0.1), Vector2(0.62, 0.44), Vector2(0.32, 0.76), Vector2(0, 0.86)])
			pen.dots(Vector2(0.31, -0.1), 0.27, true)
			pen.dots(Vector2(0.31, -0.1), 0.17)
			pen.dots(Vector2(0.29, -0.1), 0.08, true)
			pen.both([Vector2(0, 0.08), Vector2(0.11, 0.2), Vector2(0, 0.46)], true)
		"fin":
			pen.shape([Vector2(-0.72, 0.36), Vector2(-0.46, -0.16), Vector2(-0.08, -0.56), Vector2(0.5, -0.84), Vector2(0.36, -0.42), Vector2(0.4, -0.02), Vector2(0.66, 0.36)])
			for row in [0.56, 0.8]:
				var pts := []
				for i in 17:
					pts.append(Vector2(-0.9 + i * 0.1125, row + sin(i * PI / 2) * 0.07))
				pen.line(pts, 0.11)
		"bigfoot":
			pen.shape([Vector2(-0.44, -0.1), Vector2(-0.1, -0.26), Vector2(0.3, -0.18), Vector2(0.46, 0.1), Vector2(0.36, 0.5), Vector2(0.24, 0.84), Vector2(-0.02, 0.94), Vector2(-0.26, 0.8), Vector2(-0.3, 0.42)])
			pen.dot(Vector2(-0.44, -0.44), 0.21)
			pen.dot(Vector2(-0.1, -0.62), 0.15)
			pen.dot(Vector2(0.17, -0.6), 0.13)
			pen.dot(Vector2(0.4, -0.47), 0.12)
			pen.dot(Vector2(0.58, -0.26), 0.11)
		"viper":
			pen.both([Vector2(0, -0.9), Vector2(0.24, -0.78), Vector2(0.62, -0.2), Vector2(0.56, 0.12), Vector2(0.3, 0.4), Vector2(0, 0.5)])
			pen.pair([Vector2(0.16, -0.02), Vector2(0.44, -0.22), Vector2(0.4, 0.06)], true)
			pen.dots(Vector2(0.08, 0.32), 0.04, true)
			pen.line([Vector2(0, 0.46), Vector2(0, 0.74), Vector2(0.14, 0.95)], 0.07)
			pen.line([Vector2(0, 0.74), Vector2(-0.14, 0.95)], 0.07)
		"comet":
			pen.dot(Vector2(0.34, -0.34), 0.42)
			pen.shape([Vector2(0.06, -0.66), Vector2(-0.8, 0.22), Vector2(-0.02, -0.12)])
			pen.shape([Vector2(-0.02, -0.2), Vector2(-0.86, 0.86), Vector2(0.24, 0.08)])
			pen.shape([Vector2(0.14, 0.02), Vector2(-0.2, 0.86), Vector2(0.64, -0.06)])
			pen.dot(Vector2(0.44, -0.46), 0.09, true)
			pen.dot(Vector2(0.24, -0.22), 0.06, true)
		"scorpion":
			pen.shape([Vector2(-0.2, 0.08), Vector2(0.2, 0.08), Vector2(0.27, 0.36), Vector2(0.16, 0.66), Vector2(-0.16, 0.66), Vector2(-0.27, 0.36)])
			pen.line([Vector2(0, 0.12), Vector2(-0.1, -0.18), Vector2(-0.06, -0.5), Vector2(0.16, -0.72), Vector2(0.44, -0.7)], 0.17)
			pen.shape([Vector2(0.38, -0.84), Vector2(0.72, -0.62), Vector2(0.6, -0.28), Vector2(0.4, -0.54)])
			for s in [-1.0, 1.0]:
				pen.line([Vector2(0.14 * s, 0.6), Vector2(0.44 * s, 0.68), Vector2(0.62 * s, 0.52)], 0.11)
				pen.shape([Vector2(0.52 * s, 0.6), Vector2(0.5 * s, 0.32), Vector2(0.64 * s, 0.44), Vector2(0.8 * s, 0.26), Vector2(0.82 * s, 0.56), Vector2(0.68 * s, 0.68)])
				pen.line([Vector2(0.2 * s, 0.2), Vector2(0.48 * s, 0.06)], 0.07)
				pen.line([Vector2(0.24 * s, 0.36), Vector2(0.5 * s, 0.26)], 0.07)
		"wolf":
			pen.both([Vector2(0, -0.4), Vector2(0.2, -0.44), Vector2(0.44, -0.92), Vector2(0.62, -0.34), Vector2(0.86, 0.12), Vector2(0.62, 0.16), Vector2(0.62, 0.42), Vector2(0.36, 0.4), Vector2(0.2, 0.8), Vector2(0, 0.88)])
			pen.pair([Vector2(0.12, 0.08), Vector2(0.44, -0.14), Vector2(0.38, 0.1)], true)
			pen.both([Vector2(0, -0.4), Vector2(0.06, -0.3), Vector2(0, -0.02)], true)
			pen.both([Vector2(0, 0.56), Vector2(0.13, 0.56), Vector2(0, 0.76)], true)
		"gecko":
			pen.dot(Vector2(0, 0.26), 0.3)
			pen.line([Vector2(0, 0.3), Vector2(0, 0.92)], 0.26)
			for a in [-92, -46, 0, 46, 92]:
				var way := Vector2(0, -1).rotated(deg_to_rad(a))
				pen.line([Vector2(0, 0.24), Vector2(0, 0.24) + way * 0.78], 0.13)
				pen.dot(Vector2(0, 0.24) + way * (0.86 if a != 0 else 0.96), 0.17)
		"moose":
			pen.both([Vector2(0, -0.16), Vector2(0.18, -0.16), Vector2(0.2, 0.26), Vector2(0.29, 0.6), Vector2(0.2, 0.86), Vector2(0, 0.9)])
			pen.pair([Vector2(0.12, -0.12), Vector2(0.3, -0.2), Vector2(0.32, -0.56), Vector2(0.42, -0.4), Vector2(0.52, -0.82), Vector2(0.6, -0.46), Vector2(0.78, -0.78), Vector2(0.8, -0.4), Vector2(0.98, -0.5), Vector2(0.86, -0.1), Vector2(0.54, 0.06), Vector2(0.2, 0.02)])
			pen.pair([Vector2(0.2, 0.08), Vector2(0.46, 0.16), Vector2(0.24, 0.26)])
			pen.dots(Vector2(0.1, 0.18), 0.045, true)
			pen.dots(Vector2(0.12, 0.7), 0.05, true)
		"helmet":
			pen.both([Vector2(0, -0.66), Vector2(0.34, -0.6), Vector2(0.58, -0.3), Vector2(0.6, 0.4), Vector2(0.36, 0.8), Vector2(0, 0.94)])
			pen.both([Vector2(0, -0.08), Vector2(0.5, -0.16), Vector2(0.48, 0.02), Vector2(0, 0.1)], true)
			pen.line([Vector2(0, 0.0), Vector2(0, 0.74)], 0.08, true)
			for y in [0.3, 0.5]:
				pen.dots(Vector2(0.18, y), 0.045, true)
				pen.dots(Vector2(0.34, y - 0.02), 0.045, true)
			pen.shape([Vector2(0.06, -0.6), Vector2(-0.06, -0.92), Vector2(-0.44, -0.96), Vector2(-0.84, -0.6), Vector2(-0.46, -0.72), Vector2(-0.14, -0.6)])
		"flame":
			pen.shape([Vector2(0.08, -0.96), Vector2(0.18, -0.5), Vector2(0.44, -0.2), Vector2(0.52, -0.42), Vector2(0.7, 0.14), Vector2(0.56, 0.64), Vector2(0.2, 0.92), Vector2(-0.2, 0.92), Vector2(-0.56, 0.62), Vector2(-0.68, 0.14), Vector2(-0.5, -0.34), Vector2(-0.34, -0.06), Vector2(-0.16, -0.42)])
			pen.shape([Vector2(0.04, 0.02), Vector2(0.28, 0.36), Vector2(0.24, 0.64), Vector2(0, 0.8), Vector2(-0.24, 0.64), Vector2(-0.28, 0.4), Vector2(-0.1, 0.32)], true)

## Draws shapes sized to the logo.
class Pen:
	var on: CanvasItem
	var at: Vector2
	var r: float
	var c: Color
	var hole: Color

	func _init(canvas: CanvasItem, middle: Vector2, size: float, color: Color, gap: Color) -> void:
		on = canvas
		at = middle
		r = size
		c = color
		hole = gap

	func shape(pts: Array, cut := false) -> void:
		var out := PackedVector2Array()
		for p in pts:
			out.append(at + p * r)
		on.draw_colored_polygon(out, hole if cut else c)
		out.append(out[0])
		on.draw_polyline(out, hole if cut else c, 1.0, true)   # smooth edges

	## The right half, top to bottom. The left half is its mirror.
	func both(pts: Array, cut := false) -> void:
		var all := pts.duplicate()
		for i in range(pts.size() - 1, -1, -1):
			if absf(pts[i].x) > 0.001:
				all.append(Vector2(-pts[i].x, pts[i].y))
		shape(all, cut)

	## The same shape on each side.
	func pair(pts: Array, cut := false) -> void:
		shape(pts, cut)
		shape(pts.map(func(p): return Vector2(-p.x, p.y)), cut)

	func dot(p: Vector2, size: float, cut := false) -> void:
		on.draw_circle(at + p * r, size * r, hole if cut else c, true, -1.0, true)

	func dots(p: Vector2, size: float, cut := false) -> void:
		dot(p, size, cut)
		dot(Vector2(-p.x, p.y), size, cut)

	func ring(p: Vector2, size: float, wide: float) -> void:
		on.draw_arc(at + p * r, size * r, 0, TAU, 28, c, wide * r, true)

	func line(pts: Array, wide: float, cut := false) -> void:
		var out := PackedVector2Array()
		for p in pts:
			out.append(at + p * r)
			on.draw_circle(at + p * r, wide * r / 2, hole if cut else c, true, -1.0, true)   # round ends and corners
		on.draw_polyline(out, hole if cut else c, wide * r, true)
