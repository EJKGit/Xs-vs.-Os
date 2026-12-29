class_name Badge
## A team's name, logo and color. Logos are simple shapes drawn in code, so they are sharp at any size.

const SAVE := "user://badge_v1.save"
const LONGEST := 12
const COLORS := [Color("#a03b3b"), Color("#b5652b"), Color("#a8862c"), Color("#3f7a45"), Color("#2f7f78"),
	Color("#2d6485"), Color("#3b4f9a"), Color("#6f519e"), Color("#a1487a"), Color("#4b525c")]
const LOGOS := ["star", "bolt", "crown", "shield", "anchor", "peaks", "bull", "fox", "picks", "heron", "owl", "fin", "bigfoot",
	"viper", "comet", "scorpion", "wolf", "gecko", "moose", "helmet", "flame",
	"paw", "skull", "rocket", "diamond", "heart", "moon", "sun", "wave", "pine", "clover", "cactus", "snowflake", "tornado", "swords", "axe", "hammer", "gear",
	"horseshoe", "trophy", "football", "bat", "bear", "tiger", "rabbit", "eagle", "fish", "spider", "bee", "frog", "turtle", "pig", "ghost", "robot",
	"lion", "panther", "horse", "ram", "falcon", "raven", "gator", "cobra", "rhino", "elephant", "boar", "bison", "stag", "bulldog", "shark",
	"orca", "octopus", "crab", "hornet", "dragon", "phoenix", "duck", "penguin", "claws", "wings", "viking", "spartan", "pirate", "ninja", "samurai", "cowboy",
	"trident", "arrows", "cannon", "castle", "ship", "jet", "train", "target", "volcano", "storm", "planet", "hurricane", "sword", "torch", "compass"]
const LEANING := ["bolt", "heron", "fin", "comet", "wave", "axe", "hammer", "football", "eagle", "fish", "horse", "falcon", "raven", "gator", "rhino", "shark", "orca",
	"dragon", "duck", "claws", "spartan", "cannon", "ship"]   ## lit from above, not from the side

static var ready := {}       ## logos already worked out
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

# A logo is many small shapes, far too many to draw again 60 times a second. So each one is drawn once
# onto a picture of its own, and the game shows the picture.

const MOST := 60             ## pictures kept
static var studio: Node      ## where the pictures are made
static var pictures := {}

## A square picture 2r wide, drawn once by paint(canvas, middle, r).
static func picture(key: String, r: float, paint: Callable) -> Texture2D:
	return sheet("%s %d" % [key, roundi(r)], Vector2(r, r) * 2, func(on: CanvasItem): paint.call(on, Vector2(r, r), r))

static func sheet(key: String, wide: Vector2, paint: Callable) -> Texture2D:
	if pictures.has(key):
		return pictures[key].get_texture()
	if pictures.size() >= MOST:
		var oldest: String = pictures.keys()[0]
		pictures[oldest].queue_free()
		pictures.erase(oldest)
	var sharp := 2.0         # drawn at twice the size, so it stays crisp on a big screen
	var room := SubViewport.new()
	room.size = Vector2i((wide * sharp).ceil())
	room.transparent_bg = true
	room.disable_3d = true
	room.render_target_update_mode = SubViewport.UPDATE_ONCE
	var easel := Node2D.new()
	easel.scale = Vector2(sharp, sharp)
	easel.draw.connect(paint.bind(easel))
	room.add_child(easel)
	pictures[key] = room
	studio.add_child.call_deferred(room)
	return room.get_texture()

## The logo on a disc in the team's color.
static func disc(on: CanvasItem, b: Dictionary, at: Vector2, r: float) -> void:
	var edge := r + 1
	on.draw_texture_rect(picture("disc %s %s" % [b.logo, b.color.to_html()], edge, func(c: CanvasItem, mid: Vector2, _r: float): _disc(c, b, mid, r)),
		Rect2(at - Vector2(edge, edge), Vector2(edge, edge) * 2), false)

static func _disc(on: CanvasItem, b: Dictionary, at: Vector2, r: float) -> void:
	var c: Color = b.color
	on.draw_circle(at, r, Color.WHITE, true, -1.0, true)
	on.draw_circle(at, r * 0.93, c.darkened(0.45), true, -1.0, true)
	on.draw_circle(at, r * 0.86, c, true, -1.0, true)
	logo(on, b.logo, at, r * 0.67, Color.WHITE, c)

## Draws a logo about 2r wide. c is its color and hole is what shows through it.
static func logo(on: CanvasItem, which: String, at: Vector2, r: float, c: Color, hole: Color) -> void:
	if not ready.has(which):   # worked out once, then only moved and sized
		var edge := Pen.new(true, Vector2.ZERO)
		_paint(edge, which)
		var body := Pen.new(false, Vector2(1, 1.3) if which in LEANING else Vector2.RIGHT)
		_paint(body, which)
		ready[which] = edge.steps + body.in_order()
	var tints := [c, hole, c.lerp(hole, 0.26), hole.darkened(0.5)]
	var place := Transform2D(0, Vector2(r, r), 0, at)
	for s in ready[which]:
		if s.tint >= Pen.SHADE and r <= 9:   # too small for the edge and the shading
			continue
		var tint: Color = tints[s.tint]
		var pts: PackedVector2Array = place * (s.pts as PackedVector2Array)
		if s.has("cut_up"):
			RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), s.cut_up, pts, PackedColorArray([tint]))
			if s.tint != Pen.SHADE:
				pts.append(pts[0])
				on.draw_polyline(pts, tint, maxf(1.0, s.wide * r), true)
		elif pts.size() == 1:
			on.draw_circle(pts[0], s.wide * r, tint, true, -1.0, true)
		else:
			on.draw_polyline(pts, tint, s.wide * r, true)

static func _paint(pen: Pen, which: String) -> void:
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
		"paw":
			pen.both([Vector2(0, -0.04), Vector2(0.24, 0.04), Vector2(0.52, 0.42), Vector2(0.48, 0.74), Vector2(0.24, 0.8), Vector2(0, 0.7)])
			pen.dots(Vector2(0.23, -0.54), 0.2)
			pen.dots(Vector2(0.64, -0.12), 0.18)
		"skull":
			pen.dot(Vector2(0, -0.2), 0.68)
			pen.both([Vector2(0, 0.2), Vector2(0.38, 0.2), Vector2(0.36, 0.8), Vector2(0, 0.84)])
			pen.dots(Vector2(0.28, -0.12), 0.2, true)
			pen.both([Vector2(0, 0.12), Vector2(0.1, 0.34), Vector2(0, 0.34)], true)
			for x in [-0.14, 0.0, 0.14]:
				pen.line([Vector2(x, 0.58), Vector2(x, 0.82)], 0.05, true)
		"rocket":
			pen.both([Vector2(0, -0.95), Vector2(0.26, -0.6), Vector2(0.33, -0.1), Vector2(0.26, 0.42), Vector2(0, 0.42)])
			pen.pair([Vector2(0.3, -0.04), Vector2(0.66, 0.4), Vector2(0.62, 0.7), Vector2(0.24, 0.42)])
			pen.dot(Vector2(0, -0.32), 0.14, true)
			pen.both([Vector2(0, 0.5), Vector2(0.18, 0.5), Vector2(0, 0.96)])
		"diamond":
			pen.both([Vector2(0, -0.66), Vector2(0.5, -0.66), Vector2(0.92, -0.18), Vector2(0, 0.86)])
			pen.line([Vector2(-0.84, -0.18), Vector2(0.84, -0.18)], 0.06, true)
			pen.line([Vector2(-0.34, -0.18), Vector2(0, 0.72), Vector2(0.34, -0.18)], 0.06, true)
			pen.line([Vector2(-0.34, -0.18), Vector2(0, -0.6), Vector2(0.34, -0.18)], 0.06, true)
		"heart":
			pen.dots(Vector2(0.39, -0.28), 0.44)
			pen.both([Vector2(0, -0.3), Vector2(0.6, -0.3), Vector2(0.76, -0.04), Vector2(0, 0.88)])
		"moon":
			pen.dot(Vector2(-0.06, 0), 0.86)
			pen.dot(Vector2(0.3, -0.18), 0.7, true)
			var pts := []
			for k in 10:
				pts.append(Vector2(0, -0.3 if k % 2 == 0 else -0.13).rotated(k * PI / 5) + Vector2(0.38, -0.2))
			pen.shape(pts)
		"sun":
			pen.dot(Vector2.ZERO, 0.46)
			for k in 10:
				pen.shape([Vector2(-0.13, -0.55), Vector2(0.13, -0.55), Vector2(0, -0.96)].map(func(p): return p.rotated(k * TAU / 10)))
		"wave":
			pen.shape([Vector2(-0.95, 0.72), Vector2(-0.8, 0.2), Vector2(-0.44, -0.38), Vector2(0.06, -0.72), Vector2(0.52, -0.68), Vector2(0.84, -0.34), Vector2(0.86, 0.02), Vector2(0.62, -0.18), Vector2(0.34, -0.2), Vector2(0.12, 0.0), Vector2(0.16, 0.28), Vector2(0.44, 0.46), Vector2(0.95, 0.46), Vector2(0.95, 0.72)])
		"pine":
			pen.both([Vector2(0, -0.96), Vector2(0.36, -0.38), Vector2(0, -0.38)])
			pen.both([Vector2(0, -0.64), Vector2(0.52, 0.08), Vector2(0, 0.08)])
			pen.both([Vector2(0, -0.2), Vector2(0.7, 0.6), Vector2(0, 0.6)])
			pen.both([Vector2(0, 0.58), Vector2(0.13, 0.58), Vector2(0.13, 0.94), Vector2(0, 0.94)])
		"clover":
			for a in [0, 112, -112]:
				var way := deg_to_rad(a)
				for x in [-0.2, 0.2]:
					pen.dot(Vector2(x, -0.62).rotated(way), 0.26)
				pen.shape([Vector2(-0.42, -0.5).rotated(way), Vector2(0, -0.6).rotated(way), Vector2(0.42, -0.5).rotated(way), Vector2(0, 0.04).rotated(way)])
			pen.line([Vector2(0, 0), Vector2(0.06, 0.5), Vector2(0.24, 0.9)], 0.13)
		"cactus":
			pen.line([Vector2(0, 0.74), Vector2(0, -0.7)], 0.36)
			pen.line([Vector2(-0.1, 0.3), Vector2(-0.54, 0.24), Vector2(-0.54, -0.2)], 0.22)
			pen.line([Vector2(0.1, 0.06), Vector2(0.54, 0), Vector2(0.54, -0.44)], 0.22)
			pen.line([Vector2(-0.62, 0.88), Vector2(0.62, 0.88)], 0.1)
		"snowflake":
			for k in 6:
				var way := k * PI / 3
				pen.line([Vector2.ZERO, Vector2(0, -0.92).rotated(way)], 0.1)
				pen.line([Vector2(-0.24, -0.82).rotated(way), Vector2(0, -0.58).rotated(way), Vector2(0.24, -0.82).rotated(way)], 0.09)
				pen.line([Vector2(-0.15, -0.46).rotated(way), Vector2(0, -0.3).rotated(way), Vector2(0.15, -0.46).rotated(way)], 0.09)
		"tornado":
			for i in 6:
				var half := 0.8 - i * 0.14
				var x := [0.0, 0.05, -0.05, -0.02, 0.1, 0.2][i] as float
				pen.line([Vector2(x - half, -0.76 + i * 0.3), Vector2(x + half, -0.76 + i * 0.3)], 0.18)
		"swords":
			for s in [-1.0, 1.0]:
				pen.line([Vector2(-0.62 * s, 0.66), Vector2(0.66 * s, -0.82)], 0.13)
				pen.line([Vector2(-0.62 * s, 0.16), Vector2(-0.16 * s, 0.56)], 0.12)
				pen.dot(Vector2(-0.68 * s, 0.73), 0.12)
		"axe":
			pen.line([Vector2(-0.5, 0.86), Vector2(0.3, -0.78)], 0.15)
			pen.shape([Vector2(0.06, -0.62), Vector2(0.44, -0.92), Vector2(0.86, -0.62), Vector2(0.94, -0.16), Vector2(0.78, 0.3), Vector2(0.5, 0.0), Vector2(-0.08, -0.26)])
		"hammer":
			pen.line([Vector2(-0.62, 0.8), Vector2(0.2, -0.2)], 0.2)
			pen.shape([Vector2(0.9, -0.1), Vector2(0.56, 0.34), Vector2(-0.38, -0.42), Vector2(-0.04, -0.86)])
		"gear":
			pen.dot(Vector2.ZERO, 0.66)
			for k in 8:
				pen.shape([Vector2(-0.14, -0.94), Vector2(0.14, -0.94), Vector2(0.2, -0.5), Vector2(-0.2, -0.5)].map(func(p): return p.rotated(k * PI / 4)))
			pen.dot(Vector2.ZERO, 0.28, true)
		"horseshoe":
			var pts := []
			for a in range(-236, 57, 12):
				pts.append(Vector2.from_angle(deg_to_rad(a)) * 0.64 + Vector2(0, -0.06))
			pen.line(pts, 0.32)
			for i in range(2, pts.size() - 1, 4):
				pen.dot(pts[i], 0.055, true)
		"trophy":
			for x in [-0.5, 0.5]:
				pen.ring(Vector2(x, -0.48), 0.24, 0.11)
			pen.both([Vector2(0, -0.84), Vector2(0.48, -0.84), Vector2(0.42, -0.2), Vector2(0.14, 0.16), Vector2(0, 0.16)])
			pen.both([Vector2(0, 0.1), Vector2(0.09, 0.1), Vector2(0.09, 0.52), Vector2(0, 0.52)])
			pen.both([Vector2(0, 0.5), Vector2(0.34, 0.5), Vector2(0.44, 0.84), Vector2(0, 0.84)])
		"football":
			var pts := []
			for i in 28:
				var a := i * TAU / 28
				pts.append(Vector2(sin(a) * (0.36 + 0.2 * absf(sin(a))), -cos(a) * 0.96).rotated(PI / 4))
			pen.shape(pts)
			pen.line([Vector2(0, -0.34).rotated(PI / 4), Vector2(0, 0.34).rotated(PI / 4)], 0.07, true)
			for y in [-0.26, -0.09, 0.09, 0.26]:
				pen.line([Vector2(-0.13, y).rotated(PI / 4), Vector2(0.13, y).rotated(PI / 4)], 0.07, true)
		"bat":
			pen.both([Vector2(0, -0.24), Vector2(0.07, -0.26), Vector2(0.14, -0.5), Vector2(0.2, -0.16), Vector2(0.36, -0.24), Vector2(0.56, -0.56), Vector2(0.98, -0.3), Vector2(0.9, 0.3), Vector2(0.7, 0.12), Vector2(0.52, 0.36), Vector2(0.28, 0.2), Vector2(0, 0.62)])
		"bear":
			pen.dots(Vector2(0.52, -0.54), 0.27)
			pen.dot(Vector2(0, 0.06), 0.72)
			pen.dots(Vector2(0.52, -0.54), 0.11, true)
			pen.dots(Vector2(0.27, -0.1), 0.08, true)
			pen.dot(Vector2(0, 0.34), 0.3, true)
			pen.dot(Vector2(0, 0.24), 0.12)
			pen.line([Vector2(0, 0.24), Vector2(0, 0.5)], 0.05)
		"tiger":
			pen.pair([Vector2(0.2, -0.48), Vector2(0.6, -0.88), Vector2(0.74, -0.24)])
			pen.both([Vector2(0, -0.58), Vector2(0.4, -0.52), Vector2(0.74, -0.12), Vector2(0.7, 0.36), Vector2(0.34, 0.76), Vector2(0, 0.86)])
			pen.both([Vector2(0, -0.6), Vector2(0.09, -0.6), Vector2(0, -0.22)], true)
			pen.pair([Vector2(0.22, -0.58), Vector2(0.36, -0.56), Vector2(0.2, -0.26)], true)
			pen.pair([Vector2(0.78, -0.02), Vector2(0.46, 0.12), Vector2(0.78, 0.14)], true)
			pen.pair([Vector2(0.74, 0.28), Vector2(0.4, 0.34), Vector2(0.66, 0.46)], true)
			pen.pair([Vector2(0.12, 0.04), Vector2(0.38, -0.12), Vector2(0.32, 0.08)], true)
			pen.both([Vector2(0, 0.38), Vector2(0.14, 0.38), Vector2(0, 0.54)], true)
		"rabbit":
			for s in [-1.0, 1.0]:
				pen.line([Vector2(0.2 * s, 0), Vector2(0.32 * s, -0.78)], 0.3)
				pen.line([Vector2(0.24 * s, -0.24), Vector2(0.31 * s, -0.74)], 0.1, true)
			pen.dot(Vector2(0, 0.34), 0.56)
			pen.dots(Vector2(0.23, 0.24), 0.085, true)
			pen.both([Vector2(0, 0.42), Vector2(0.1, 0.42), Vector2(0, 0.54)], true)
			pen.line([Vector2(0, 0.52), Vector2(0, 0.7)], 0.05, true)
		"eagle":
			pen.both([Vector2(0, -0.44), Vector2(0.14, -0.3), Vector2(0.32, -0.32), Vector2(0.6, -0.6), Vector2(0.98, -0.72), Vector2(0.94, -0.34), Vector2(0.8, -0.3), Vector2(0.82, -0.04), Vector2(0.62, -0.02), Vector2(0.6, 0.2), Vector2(0.36, 0.16), Vector2(0.18, 0.3), Vector2(0.3, 0.76), Vector2(0, 0.66)])
			pen.dot(Vector2(0, -0.54), 0.18)
			pen.shape([Vector2(0.08, -0.7), Vector2(0.38, -0.5), Vector2(0.08, -0.44)])
			pen.dot(Vector2(0.05, -0.58), 0.045, true)
		"fish":
			pen.shape([Vector2(-0.46, 0.02), Vector2(-0.12, -0.36), Vector2(0.34, -0.44), Vector2(0.74, -0.2), Vector2(0.95, 0.06), Vector2(0.72, 0.3), Vector2(0.3, 0.44), Vector2(-0.14, 0.36)])
			pen.shape([Vector2(-0.34, 0.02), Vector2(-0.92, -0.48), Vector2(-0.74, 0.02), Vector2(-0.92, 0.5)])
			pen.shape([Vector2(-0.08, -0.34), Vector2(0.06, -0.72), Vector2(0.44, -0.4)])
			pen.dot(Vector2(0.62, -0.06), 0.08, true)
			pen.line([Vector2(0.36, -0.26), Vector2(0.28, 0.02), Vector2(0.36, 0.28)], 0.06, true)
		"spider":
			for s in [-1.0, 1.0]:
				for leg in [[Vector2(0.1, -0.12), Vector2(0.46, -0.5), Vector2(0.5, -0.92)], [Vector2(0.1, -0.06), Vector2(0.64, -0.2), Vector2(0.92, -0.52)],
						[Vector2(0.1, 0.04), Vector2(0.66, 0.12), Vector2(0.94, 0.46)], [Vector2(0.1, 0.12), Vector2(0.5, 0.44), Vector2(0.56, 0.92)]]:
					pen.line(leg.map(func(p): return Vector2(p.x * s, p.y)), 0.09)
			pen.dot(Vector2(0, 0.28), 0.36)
			pen.dot(Vector2(0, -0.22), 0.22)
			pen.both([Vector2(0, 0.26), Vector2(0.13, 0.1), Vector2(0.13, 0.48), Vector2(0, 0.3)], true)
		"bee":
			pen.dots(Vector2(0.48, -0.3), 0.3)
			pen.dots(Vector2(0.44, 0.12), 0.2)
			pen.both([Vector2(0, -0.66), Vector2(0.34, -0.5), Vector2(0.46, 0.1), Vector2(0.32, 0.6), Vector2(0, 0.98)], true)
			pen.both([Vector2(0, -0.6), Vector2(0.24, -0.46), Vector2(0.36, 0.1), Vector2(0.24, 0.56), Vector2(0, 0.92)])
			for y in [-0.12, 0.16, 0.44]:
				pen.line([Vector2(-0.34, y), Vector2(0.34, y)], 0.12, true)
			for s in [-1.0, 1.0]:
				pen.line([Vector2(0.08 * s, -0.54), Vector2(0.24 * s, -0.9)], 0.07)
		"frog":
			pen.dots(Vector2(0.44, -0.44), 0.29)
			pen.both([Vector2(0, -0.4), Vector2(0.5, -0.38), Vector2(0.88, 0.04), Vector2(0.8, 0.46), Vector2(0.4, 0.74), Vector2(0, 0.8)])
			pen.dots(Vector2(0.44, -0.46), 0.13, true)
			pen.line([Vector2(-0.6, 0.18), Vector2(-0.24, 0.38), Vector2(0.24, 0.38), Vector2(0.6, 0.18)], 0.08, true)
			pen.dots(Vector2(0.1, -0.08), 0.04, true)
		"turtle":
			pen.dot(Vector2(0, -0.74), 0.21)
			pen.dots(Vector2(0.54, -0.38), 0.2)
			pen.dots(Vector2(0.5, 0.52), 0.18)
			pen.both([Vector2(0, 0.5), Vector2(0.1, 0.6), Vector2(0, 0.94)])
			pen.dot(Vector2(0, 0.06), 0.64, true)
			pen.dot(Vector2(0, 0.06), 0.57)
			var hex := []
			for k in 7:
				hex.append(Vector2(0, -0.27).rotated(k * PI / 3) + Vector2(0, 0.06))
				pen.line([hex[k], (hex[k] - Vector2(0, 0.06)) * 2.0 + Vector2(0, 0.06)], 0.06, true)
			pen.line(hex, 0.06, true)
		"pig":
			pen.pair([Vector2(0.2, -0.48), Vector2(0.66, -0.86), Vector2(0.7, -0.2)])
			pen.dot(Vector2(0, 0.08), 0.7)
			pen.dots(Vector2(0.32, -0.16), 0.08, true)
			pen.dot(Vector2(0, 0.28), 0.31, true)
			pen.dots(Vector2(0.11, 0.28), 0.075)
		"ghost":
			var pts := []
			for a in range(180, 361, 15):
				pts.append(Vector2.from_angle(deg_to_rad(a)) * 0.62 + Vector2(0, -0.26))
			pts.append_array([Vector2(0.62, 0.84), Vector2(0.41, 0.6), Vector2(0.2, 0.84), Vector2(0, 0.6), Vector2(-0.2, 0.84), Vector2(-0.41, 0.6), Vector2(-0.62, 0.84)])
			pen.shape(pts)
			pen.dots(Vector2(0.23, -0.24), 0.13, true)
			pen.dot(Vector2(0, 0.12), 0.11, true)
		"robot":
			pen.line([Vector2(0, -0.4), Vector2(0, -0.76)], 0.09)
			pen.dot(Vector2(0, -0.8), 0.13)
			pen.both([Vector2(0, -0.46), Vector2(0.54, -0.46), Vector2(0.64, -0.36), Vector2(0.64, 0.6), Vector2(0.54, 0.7), Vector2(0, 0.7)])
			pen.pair([Vector2(0.7, -0.12), Vector2(0.88, -0.12), Vector2(0.88, 0.34), Vector2(0.7, 0.34)])
			pen.dots(Vector2(0.27, -0.06), 0.16, true)
			pen.line([Vector2(-0.3, 0.4), Vector2(0.3, 0.4)], 0.12, true)
		"lion":
			for k in 14:
				pen.shape([Vector2(-0.24, -0.6), Vector2(0, -0.97), Vector2(0.24, -0.6)].map(func(p): return p.rotated(k * TAU / 14)))
			pen.dot(Vector2.ZERO, 0.72)
			pen.dot(Vector2(0, 0.04), 0.6, true)
			pen.dots(Vector2(0.4, -0.42), 0.17)
			pen.both([Vector2(0, -0.46), Vector2(0.3, -0.42), Vector2(0.48, -0.12), Vector2(0.4, 0.22), Vector2(0.26, 0.54), Vector2(0, 0.66)])
			pen.pair([Vector2(0.1, -0.06), Vector2(0.34, -0.18), Vector2(0.28, 0.02)], true)
			pen.both([Vector2(0, 0.16), Vector2(0.16, 0.16), Vector2(0, 0.36)], true)
			pen.line([Vector2(0, 0.32), Vector2(0, 0.46)], 0.06, true)
			pen.line([Vector2(0, 0.46), Vector2(0.16, 0.52)], 0.05, true); pen.line([Vector2(0, 0.46), Vector2(-0.16, 0.52)], 0.05, true)
		"panther":
			pen.dots(Vector2(0.5, -0.5), 0.24)
			pen.both([Vector2(0, -0.6), Vector2(0.36, -0.58), Vector2(0.66, -0.3), Vector2(0.74, 0.1), Vector2(0.52, 0.5), Vector2(0.3, 0.82), Vector2(0, 0.88)])
			pen.dots(Vector2(0.5, -0.52), 0.1, true)
			pen.pair([Vector2(0.12, -0.02), Vector2(0.48, -0.22), Vector2(0.42, 0.04)], true)
			pen.both([Vector2(0, 0.26), Vector2(0.2, 0.26), Vector2(0.12, 0.4), Vector2(0, 0.44)], true)
			pen.both([Vector2(0, 0.54), Vector2(0.24, 0.5), Vector2(0.2, 0.74), Vector2(0.12, 0.6), Vector2(0, 0.66)], true)
			pen.pair([Vector2(0.16, -0.44), Vector2(0.3, -0.4), Vector2(0.14, -0.26)], true)
		"horse":
			pen.shape([Vector2(-0.72, 0.9), Vector2(-0.7, 0.3), Vector2(-0.56, -0.2), Vector2(-0.28, -0.56), Vector2(-0.04, -0.7), Vector2(0, -0.96), Vector2(0.18, -0.72), Vector2(0.4, -0.52), Vector2(0.62, -0.1), Vector2(0.86, 0.22), Vector2(0.82, 0.44), Vector2(0.62, 0.54), Vector2(0.42, 0.42), Vector2(0.16, 0.3), Vector2(0.08, 0.5), Vector2(0.22, 0.9)])
			pen.shape([Vector2(-0.94, 0.7), Vector2(-0.92, 0.2), Vector2(-0.8, 0.16), Vector2(-0.84, -0.1), Vector2(-0.7, -0.16), Vector2(-0.68, -0.42), Vector2(-0.5, -0.46), Vector2(-0.42, -0.72), Vector2(-0.12, -0.8), Vector2(-0.3, -0.62), Vector2(-0.52, -0.3), Vector2(-0.68, 0.1), Vector2(-0.76, 0.7)])
			pen.shape([Vector2(0.2, -0.36), Vector2(0.42, -0.24), Vector2(0.28, -0.16)], true)
			pen.dot(Vector2(0.7, 0.26), 0.06, true)
			pen.line([Vector2(0.76, 0.42), Vector2(0.54, 0.36)], 0.05, true)
			pen.line([Vector2(0, 0.26), Vector2(-0.12, 0.02), Vector2(-0.02, -0.24)], 0.05, true)
		"ram":
			for s in [-1.0, 1.0]:
				var pts := []
				for k in 15:
					var a := -2.2 + k * 0.42
					var far := 0.42 - k * 0.022
					pts.append(Vector2((0.54 + cos(a) * far) * s, -0.12 + sin(a) * far))
				pen.line(pts, 0.2)
			pen.both([Vector2(0, -0.56), Vector2(0.24, -0.5), Vector2(0.32, -0.1), Vector2(0.24, 0.4), Vector2(0.14, 0.8), Vector2(0, 0.86)])
			pen.pair([Vector2(0.1, -0.04), Vector2(0.26, -0.12), Vector2(0.22, 0.04)], true)
			pen.pair([Vector2(0.04, 0.6), Vector2(0.14, 0.54), Vector2(0.1, 0.66)], true)
			pen.both([Vector2(0, -0.5), Vector2(0.05, -0.44), Vector2(0, -0.2)], true)
		"falcon":
			pen.shape([Vector2(-0.95, 0.5), Vector2(-0.6, -0.1), Vector2(-0.3, -0.52), Vector2(0.1, -0.7), Vector2(0.46, -0.62), Vector2(0.72, -0.36), Vector2(0.92, 0), Vector2(0.86, 0.34), Vector2(0.66, 0.12), Vector2(0.44, 0.12), Vector2(0.3, 0.3), Vector2(0.36, 0.62), Vector2(0.06, 0.46), Vector2(0, 0.8), Vector2(-0.24, 0.52), Vector2(-0.4, 0.84), Vector2(-0.52, 0.5)])
			pen.shape([Vector2(0.3, -0.38), Vector2(0.56, -0.28), Vector2(0.42, -0.18), Vector2(0.26, -0.22)], true)
			pen.line([Vector2(0.5, 0.02), Vector2(0.76, 0.02)], 0.06, true)
			pen.shape([Vector2(0.2, -0.06), Vector2(0.34, 0.06), Vector2(0.2, 0.3), Vector2(0.12, 0.1)], true)
			pen.line([Vector2(-0.6, 0.26), Vector2(-0.2, -0.2)], 0.06, true)
			pen.line([Vector2(-0.36, 0.4), Vector2(-0.04, -0)], 0.06, true)
		"raven":
			pen.shape([Vector2(-0.92, 0.72), Vector2(-0.62, 0.2), Vector2(-0.42, -0.14), Vector2(-0.12, -0.5), Vector2(0.2, -0.62), Vector2(0.46, -0.52), Vector2(0.95, -0.3), Vector2(0.5, -0.24), Vector2(0.42, 0.02), Vector2(0.24, 0.4), Vector2(-0.12, 0.62), Vector2(-0.4, 0.64), Vector2(-0.6, 0.78)])
			pen.dot(Vector2(0.3, -0.4), 0.065, true)
			pen.shape([Vector2(-0.5, 0.34), Vector2(-0.16, -0.12), Vector2(0.1, -0.1), Vector2(0.06, 0.18), Vector2(-0.16, 0.42)], true)
			pen.shape([Vector2(-0.4, 0.3), Vector2(-0.12, -0.03), Vector2(0.02, -0.02), Vector2(-0.02, 0.15), Vector2(-0.16, 0.3)])
			pen.line([Vector2(-0.08, 0.6), Vector2(-0.04, 0.92)], 0.07)
			pen.line([Vector2(0.12, 0.5), Vector2(0.18, 0.92)], 0.07)
			pen.line([Vector2(-0.16, 0.94), Vector2(0.04, 0.94)], 0.06)
			pen.line([Vector2(0.08, 0.94), Vector2(0.3, 0.94)], 0.06)
		"gator":
			pen.shape([Vector2(-0.95, -0.1), Vector2(-0.7, -0.36), Vector2(-0.46, -0.4), Vector2(-0.36, -0.62), Vector2(-0.12, -0.6), Vector2(-0.02, -0.36), Vector2(0.5, -0.26), Vector2(0.7, -0.36), Vector2(0.92, -0.22), Vector2(0.92, -0.02), Vector2(0.62, 0.04), Vector2(-0.2, 0.04), Vector2(-0.2, 0.14), Vector2(0.86, 0.3), Vector2(0.8, 0.5), Vector2(0.2, 0.56), Vector2(-0.5, 0.52), Vector2(-0.88, 0.34)])
			for i in 6:
				pen.shape([Vector2(-0.1 + i * 0.16, 0), Vector2(0.02 + i * 0.16, 0), Vector2(-0.04 + i * 0.16, 0.16)])
			for i in 5:
				pen.shape([Vector2(0.0 + i * 0.16, 0.26), Vector2(0.12 + i * 0.16, 0.28), Vector2(0.06 + i * 0.16, 0.13)])
			pen.dot(Vector2(-0.22, -0.42), 0.08, true)
			pen.dot(Vector2(0.78, -0.22), 0.045, true)
		"cobra":
			pen.both([Vector2(0, -0.95), Vector2(0.2, -0.86), Vector2(0.3, -0.62), Vector2(0.62, -0.4), Vector2(0.72, 0), Vector2(0.5, 0.34), Vector2(0.24, 0.5), Vector2(0.22, 0.7), Vector2(0, 0.7)])
			pen.line([Vector2(-0.5, 0.84), Vector2(0.5, 0.84)], 0.24)
			pen.pair([Vector2(0.4, -0.26), Vector2(0.54, 0), Vector2(0.38, 0.22), Vector2(0.28, 0)], true)
			pen.dots(Vector2(0.12, -0.68), 0.05, true)
			pen.line([Vector2(-0.14, -0.2), Vector2(0.14, -0.2)], 0.06, true)
			pen.line([Vector2(-0.16, 0.02), Vector2(0.16, 0.02)], 0.06, true)
			pen.line([Vector2(-0.14, 0.24), Vector2(0.14, 0.24)], 0.06, true)
			pen.line([Vector2(-0.12, 0.46), Vector2(0.12, 0.46)], 0.06, true)
		"rhino":
			pen.shape([Vector2(-0.95, -0.3), Vector2(-0.72, -0.52), Vector2(-0.62, -0.86), Vector2(-0.44, -0.58), Vector2(-0.1, -0.44), Vector2(0.14, -0.3), Vector2(0.26, -0.56), Vector2(0.36, -0.2), Vector2(0.52, -0.14), Vector2(0.72, -0.8), Vector2(0.92, -0.1), Vector2(0.86, 0.32), Vector2(0.62, 0.48), Vector2(0.3, 0.38), Vector2(0.02, 0.42), Vector2(-0.2, 0.66), Vector2(-0.7, 0.8), Vector2(-0.95, 0.6)])
			pen.shape([Vector2(0, -0.12), Vector2(0.18, -0.06), Vector2(0.04, 0.02)], true)
			pen.dot(Vector2(0.74, 0.16), 0.055, true)
			pen.line([Vector2(0.8, 0.34), Vector2(0.54, 0.3)], 0.05, true)
			pen.line([Vector2(-0.4, -0.3), Vector2(-0.3, 0.1), Vector2(-0.46, 0.44)], 0.06, true)
		"elephant":
			pen.pair([Vector2(0.28, -0.5), Vector2(0.62, -0.7), Vector2(0.95, -0.42), Vector2(0.94, 0.06), Vector2(0.7, 0.36), Vector2(0.42, 0.2)])
			pen.both([Vector2(0, -0.72), Vector2(0.24, -0.68), Vector2(0.36, -0.4), Vector2(0.34, 0), Vector2(0.2, 0.24), Vector2(0.15, 0.6), Vector2(0.18, 0.92), Vector2(0, 0.95)])
			pen.pair([Vector2(0.24, 0.3), Vector2(0.36, 0.26), Vector2(0.5, 0.66), Vector2(0.42, 0.78), Vector2(0.3, 0.6)])
			pen.dots(Vector2(0.2, -0.18), 0.055, true)
			pen.line([Vector2(-0.12, 0.3), Vector2(0.12, 0.3)], 0.05, true)
			pen.line([Vector2(-0.1, 0.48), Vector2(0.1, 0.48)], 0.05, true)
			pen.line([Vector2(-0.1, 0.66), Vector2(0.1, 0.66)], 0.05, true)
			pen.line([Vector2(0.32, -0.42), Vector2(0.42, -0.1), Vector2(0.36, 0.12)], 0.05, true); pen.line([Vector2(-0.32, -0.42), Vector2(-0.42, -0.1), Vector2(-0.36, 0.12)], 0.05, true)
		"boar":
			pen.pair([Vector2(0.3, -0.42), Vector2(0.5, -0.84), Vector2(0.7, -0.3)])
			pen.both([Vector2(0, -0.96), Vector2(0.08, -0.66), Vector2(0.2, -0.86), Vector2(0.24, -0.56), Vector2(0.44, -0.5), Vector2(0.62, -0.08), Vector2(0.46, 0.3), Vector2(0.32, 0.66), Vector2(0, 0.76)])
			pen.pair([Vector2(0.12, -0.06), Vector2(0.4, -0.22), Vector2(0.32, 0.02)], true)
			pen.dot(Vector2(0, 0.44), 0.23, true)
			pen.dots(Vector2(0.09, 0.44), 0.07)
			pen.pair([Vector2(0.32, 0.6), Vector2(0.46, 0.5), Vector2(0.64, 0.02), Vector2(0.62, 0.44), Vector2(0.44, 0.72)])
		"bison":
			pen.pair([Vector2(0.36, -0.3), Vector2(0.62, -0.26), Vector2(0.72, -0.5), Vector2(0.66, -0.8), Vector2(0.92, -0.46), Vector2(0.84, -0.1), Vector2(0.54, 0.02)])
			pen.both([Vector2(0, -0.7), Vector2(0.24, -0.76), Vector2(0.46, -0.54), Vector2(0.54, -0.2), Vector2(0.44, 0.14), Vector2(0.36, 0.5), Vector2(0.2, 0.64), Vector2(0.12, 0.95), Vector2(0, 0.98)])
			pen.pair([Vector2(0.14, -0.02), Vector2(0.32, -0.12), Vector2(0.28, 0.06)], true)
			pen.dots(Vector2(0.09, 0.4), 0.05, true)
			pen.line([Vector2(0.06, -0.62), Vector2(0.12, -0.4)], 0.05, true); pen.line([Vector2(-0.06, -0.62), Vector2(-0.12, -0.4)], 0.05, true)
			pen.line([Vector2(0.26, -0.62), Vector2(0.3, -0.38)], 0.05, true); pen.line([Vector2(-0.26, -0.62), Vector2(-0.3, -0.38)], 0.05, true)
		"stag":
			pen.line([Vector2(0.14, -0.2), Vector2(0.36, -0.46), Vector2(0.44, -0.92)], 0.09); pen.line([Vector2(-0.14, -0.2), Vector2(-0.36, -0.46), Vector2(-0.44, -0.92)], 0.09)
			pen.line([Vector2(0.34, -0.44), Vector2(0.7, -0.52), Vector2(0.86, -0.86)], 0.08); pen.line([Vector2(-0.34, -0.44), Vector2(-0.7, -0.52), Vector2(-0.86, -0.86)], 0.08)
			pen.line([Vector2(0.24, -0.32), Vector2(0.16, -0.6), Vector2(0.2, -0.86)], 0.08); pen.line([Vector2(-0.24, -0.32), Vector2(-0.16, -0.6), Vector2(-0.2, -0.86)], 0.08)
			pen.line([Vector2(0.58, -0.5), Vector2(0.6, -0.8)], 0.07); pen.line([Vector2(-0.58, -0.5), Vector2(-0.6, -0.8)], 0.07)
			pen.pair([Vector2(0.2, -0.1), Vector2(0.6, -0.16), Vector2(0.44, 0.08), Vector2(0.22, 0.1)])
			pen.both([Vector2(0, -0.24), Vector2(0.22, -0.2), Vector2(0.24, 0.2), Vector2(0.14, 0.62), Vector2(0.12, 0.86), Vector2(0, 0.92)])
			pen.pair([Vector2(0.08, 0.08), Vector2(0.19, 0), Vector2(0.17, 0.14)], true)
			pen.both([Vector2(0, 0.7), Vector2(0.1, 0.7), Vector2(0, 0.82)], true)
		"bulldog":
			pen.pair([Vector2(0.32, -0.52), Vector2(0.7, -0.7), Vector2(0.82, -0.28), Vector2(0.58, -0.14)])
			pen.both([Vector2(0, -0.62), Vector2(0.36, -0.6), Vector2(0.6, -0.3), Vector2(0.66, 0.06), Vector2(0.82, 0.34), Vector2(0.72, 0.7), Vector2(0.4, 0.86), Vector2(0, 0.84)])
			pen.pair([Vector2(0.14, -0.14), Vector2(0.4, -0.24), Vector2(0.36, -0.02)], true)
			pen.both([Vector2(0, 0.04), Vector2(0.18, 0.06), Vector2(0.12, 0.22), Vector2(0, 0.26)], true)
			pen.line([Vector2(0, 0.26), Vector2(0.2, 0.44), Vector2(0.48, 0.42), Vector2(0.56, 0.6)], 0.07, true); pen.line([Vector2(0, 0.26), Vector2(-0.2, 0.44), Vector2(-0.48, 0.42), Vector2(-0.56, 0.6)], 0.07, true)
			pen.pair([Vector2(0.22, 0.52), Vector2(0.36, 0.52), Vector2(0.29, 0.3)])
			pen.both([Vector2(0, -0.6), Vector2(0.05, -0.56), Vector2(0, -0.24)], true)
		"shark":
			pen.shape([Vector2(-0.95, 0.02), Vector2(-0.6, -0.3), Vector2(-0.2, -0.42), Vector2(0, -0.92), Vector2(0.24, -0.44), Vector2(0.6, -0.3), Vector2(0.95, 0.04), Vector2(0.7, 0.16), Vector2(0.36, 0.16), Vector2(0.52, 0.4), Vector2(0.3, 0.56), Vector2(-0.1, 0.56), Vector2(-0.16, 0.86), Vector2(-0.4, 0.5), Vector2(-0.8, 0.36)])
			pen.dot(Vector2(0.5, -0.1), 0.06, true)
			pen.line([Vector2(0.06, -0.18), Vector2(0, 0.1)], 0.05, true)
			pen.line([Vector2(-0.08, -0.2), Vector2(-0.14, 0.08)], 0.05, true)
			pen.line([Vector2(-0.22, -0.2), Vector2(-0.28, 0.06)], 0.05, true)
			for i in 4:
				pen.shape([Vector2(0.42 + i * 0.1, 0.12), Vector2(0.52 + i * 0.1, 0.1), Vector2(0.48 + i * 0.1, 0.24)])
		"orca":
			pen.shape([Vector2(-0.92, -0.42), Vector2(-0.7, -0.3), Vector2(-0.62, -0.66), Vector2(-0.44, -0.24), Vector2(-0.34, 0.02), Vector2(-0.1, -0.24), Vector2(0.02, -0.84), Vector2(0.24, -0.42), Vector2(0.62, -0.3), Vector2(0.94, 0.04), Vector2(0.86, 0.3), Vector2(0.5, 0.44), Vector2(0.3, 0.46), Vector2(0.2, 0.86), Vector2(0.02, 0.5), Vector2(-0.36, 0.38), Vector2(-0.6, 0.02)])
			pen.shape([Vector2(0.42, -0.14), Vector2(0.66, -0.08), Vector2(0.6, 0.04), Vector2(0.42, 0.02)], true)
			pen.shape([Vector2(0.9, 0.18), Vector2(0.6, 0.24), Vector2(0.2, 0.2), Vector2(-0.1, 0.24), Vector2(0.16, 0.36), Vector2(0.56, 0.36)], true)
			pen.shape([Vector2(-0.02, -0.1), Vector2(0.14, -0.16), Vector2(0.1, -0.02)], true)
		"octopus":
			pen.both([Vector2(0, -0.92), Vector2(0.36, -0.84), Vector2(0.58, -0.5), Vector2(0.52, -0.1), Vector2(0.34, 0.16), Vector2(0, 0.2)])
			pen.line([Vector2(0.36, 0.02), Vector2(0.62, 0.16), Vector2(0.86, 0.02), Vector2(0.9, -0.2)], 0.15); pen.line([Vector2(-0.36, 0.02), Vector2(-0.62, 0.16), Vector2(-0.86, 0.02), Vector2(-0.9, -0.2)], 0.15)
			pen.line([Vector2(0.28, 0.1), Vector2(0.5, 0.42), Vector2(0.84, 0.42)], 0.15); pen.line([Vector2(-0.28, 0.1), Vector2(-0.5, 0.42), Vector2(-0.84, 0.42)], 0.15)
			pen.line([Vector2(0.16, 0.12), Vector2(0.26, 0.56), Vector2(0.56, 0.8)], 0.15); pen.line([Vector2(-0.16, 0.12), Vector2(-0.26, 0.56), Vector2(-0.56, 0.8)], 0.15)
			pen.line([Vector2(0.05, 0.12), Vector2(0.06, 0.6), Vector2(0.2, 0.9)], 0.15); pen.line([Vector2(-0.05, 0.12), Vector2(-0.06, 0.6), Vector2(-0.2, 0.9)], 0.15)
			pen.dots(Vector2(0.2, -0.3), 0.12, true)
			pen.dots(Vector2(0.2, -0.28), 0.05)
		"crab":
			pen.line([Vector2(0.4, 0.12), Vector2(0.66, -0.1), Vector2(0.6, -0.36)], 0.13); pen.line([Vector2(-0.4, 0.12), Vector2(-0.66, -0.1), Vector2(-0.6, -0.36)], 0.13)
			pen.pair([Vector2(0.46, -0.42), Vector2(0.44, -0.86), Vector2(0.62, -0.6), Vector2(0.84, -0.84), Vector2(0.86, -0.4), Vector2(0.66, -0.22)])
			pen.line([Vector2(0.46, 0.3), Vector2(0.78, 0.26), Vector2(0.92, 0.48)], 0.09); pen.line([Vector2(-0.46, 0.3), Vector2(-0.78, 0.26), Vector2(-0.92, 0.48)], 0.09)
			pen.line([Vector2(0.42, 0.44), Vector2(0.7, 0.5), Vector2(0.76, 0.74)], 0.09); pen.line([Vector2(-0.42, 0.44), Vector2(-0.7, 0.5), Vector2(-0.76, 0.74)], 0.09)
			pen.line([Vector2(0.3, 0.54), Vector2(0.48, 0.68), Vector2(0.46, 0.9)], 0.09); pen.line([Vector2(-0.3, 0.54), Vector2(-0.48, 0.68), Vector2(-0.46, 0.9)], 0.09)
			pen.both([Vector2(0, -0.12), Vector2(0.36, -0.1), Vector2(0.6, 0.18), Vector2(0.42, 0.52), Vector2(0.14, 0.64), Vector2(0, 0.64)])
			pen.line([Vector2(0.16, -0.1), Vector2(0.18, -0.34)], 0.07); pen.line([Vector2(-0.16, -0.1), Vector2(-0.18, -0.34)], 0.07)
			pen.dots(Vector2(0.18, -0.36), 0.09)
			pen.line([Vector2(0, 0.42), Vector2(0.2, 0.36)], 0.06, true); pen.line([Vector2(0, 0.42), Vector2(-0.2, 0.36)], 0.06, true)
		"hornet":
			pen.pair([Vector2(0.12, -0.24), Vector2(0.7, -0.72), Vector2(0.95, -0.5), Vector2(0.74, -0.12), Vector2(0.3, 0)])
			pen.pair([Vector2(0.2, 0), Vector2(0.7, 0.06), Vector2(0.76, 0.3), Vector2(0.4, 0.3)])
			pen.dot(Vector2(0, -0.6), 0.24)
			pen.dot(Vector2(0, -0.18), 0.24)
			pen.both([Vector2(0, 0), Vector2(0.26, 0.12), Vector2(0.28, 0.4), Vector2(0.14, 0.7), Vector2(0, 0.98)])
			pen.line([Vector2(-0.24, 0.26), Vector2(0.24, 0.26)], 0.09, true)
			pen.line([Vector2(-0.2, 0.5), Vector2(0.2, 0.5)], 0.09, true)
			pen.pair([Vector2(0.06, -0.6), Vector2(0.22, -0.74), Vector2(0.2, -0.52)], true)
			pen.line([Vector2(0.1, -0.78), Vector2(0.26, -0.95)], 0.06); pen.line([Vector2(-0.1, -0.78), Vector2(-0.26, -0.95)], 0.06)
		"dragon":
			pen.shape([Vector2(-0.9, 0.86), Vector2(-0.86, 0.3), Vector2(-0.66, -0.08), Vector2(-0.95, -0.2), Vector2(-0.6, -0.34), Vector2(-0.8, -0.7), Vector2(-0.36, -0.54), Vector2(-0.36, -0.95), Vector2(-0.02, -0.62), Vector2(0.24, -0.52), Vector2(0.5, -0.34), Vector2(0.74, -0.4), Vector2(0.94, -0.12), Vector2(0.9, 0.06), Vector2(0.6, 0.1), Vector2(0.2, 0.1), Vector2(0.24, 0.2), Vector2(0.76, 0.32), Vector2(0.62, 0.5), Vector2(0.2, 0.52), Vector2(-0.1, 0.4), Vector2(-0.3, 0.52), Vector2(-0.28, 0.86)])
			pen.shape([Vector2(0, -0.34), Vector2(0.3, -0.28), Vector2(0.12, -0.16)], true)
			pen.dot(Vector2(0.8, -0.14), 0.045, true)
			for i in 4:
				pen.shape([Vector2(0.3 + i * 0.14, 0.06), Vector2(0.42 + i * 0.14, 0.05), Vector2(0.37 + i * 0.14, 0.2)])
			pen.line([Vector2(-0.6, 0.5), Vector2(-0.44, 0.14), Vector2(-0.2, 0)], 0.06, true)
		"phoenix":
			pen.both([Vector2(0, -0.62), Vector2(0.12, -0.4), Vector2(0.3, -0.36), Vector2(0.5, -0.6), Vector2(0.5, -0.92), Vector2(0.76, -0.66), Vector2(0.95, -0.24), Vector2(0.8, -0.26), Vector2(0.84, 0.06), Vector2(0.62, -0.02), Vector2(0.56, 0.26), Vector2(0.36, 0.1), Vector2(0.2, 0.2), Vector2(0.38, 0.56), Vector2(0.3, 0.92), Vector2(0.12, 0.66), Vector2(0, 0.98)])
			pen.dot(Vector2(0, -0.68), 0.17)
			pen.shape([Vector2(0.1, -0.84), Vector2(0.36, -0.66), Vector2(0.1, -0.58)])
			pen.pair([Vector2(0.02, -0.84), Vector2(0.1, -0.98), Vector2(0.06, -0.76)])
			pen.dot(Vector2(0.04, -0.72), 0.045, true)
			pen.both([Vector2(0, -0.2), Vector2(0.1, -0.04), Vector2(0, 0.3)], true)
		"duck":
			pen.dot(Vector2(-0.04, -0.36), 0.46)
			pen.shape([Vector2(0.3, -0.42), Vector2(0.62, -0.3), Vector2(0.95, -0.32), Vector2(0.9, -0.12), Vector2(0.6, -0.04), Vector2(0.28, -0.12)])
			pen.shape([Vector2(-0.42, -0.1), Vector2(0.3, -0.02), Vector2(0.36, 0.3), Vector2(0.56, 0.86), Vector2(-0.6, 0.86), Vector2(-0.46, 0.3)])
			pen.shape([Vector2(-0.42, -0.6), Vector2(-0.66, -0.84), Vector2(-0.3, -0.76)])
			pen.dot(Vector2(0.12, -0.44), 0.07, true)
			pen.line([Vector2(0.36, -0.22), Vector2(0.86, -0.22)], 0.05, true)
			pen.line([Vector2(-0.42, 0.16), Vector2(0.3, 0.2)], 0.09, true)
		"penguin":
			pen.both([Vector2(0, -0.92), Vector2(0.26, -0.84), Vector2(0.38, -0.54), Vector2(0.5, -0.1), Vector2(0.54, 0.4), Vector2(0.36, 0.8), Vector2(0, 0.86)])
			pen.pair([Vector2(0.46, -0.2), Vector2(0.8, 0.3), Vector2(0.7, 0.42), Vector2(0.5, 0.2)])
			pen.both([Vector2(0, -0.3), Vector2(0.2, -0.24), Vector2(0.32, 0.2), Vector2(0.24, 0.6), Vector2(0, 0.68)], true)
			pen.dots(Vector2(0.15, -0.6), 0.07, true)
			pen.both([Vector2(0, -0.52), Vector2(0.12, -0.44), Vector2(0, -0.32)], true)
			pen.pair([Vector2(0.1, 0.8), Vector2(0.4, 0.8), Vector2(0.44, 0.94), Vector2(0.08, 0.94)])
		"claws":
			pen.shape([Vector2(-0.52, -0.9), Vector2(-0.3, -0.4), Vector2(-0.32, 0.1), Vector2(-0.5, 0.55), Vector2(-0.8, 0.92), Vector2(-0.62, 0.3), Vector2(-0.58, -0.2)])
			pen.shape([Vector2(-0.04, -0.9), Vector2(0.18, -0.4), Vector2(0.16, 0.1), Vector2(-0.02, 0.55), Vector2(-0.32, 0.92), Vector2(-0.14, 0.3), Vector2(-0.1, -0.2)])
			pen.shape([Vector2(0.44, -0.9), Vector2(0.66, -0.4), Vector2(0.64, 0.1), Vector2(0.46, 0.55), Vector2(0.16, 0.92), Vector2(0.34, 0.3), Vector2(0.38, -0.2)])
		"wings":
			pen.both([Vector2(0, -0.16), Vector2(0.12, -0.34), Vector2(0.4, -0.6), Vector2(0.96, -0.76), Vector2(0.88, -0.4), Vector2(0.8, -0.36), Vector2(0.8, -0.1), Vector2(0.68, -0.06), Vector2(0.64, 0.18), Vector2(0.5, 0.2), Vector2(0.42, 0.42), Vector2(0.22, 0.36), Vector2(0.1, 0.6), Vector2(0, 0.7)])
			pen.line([Vector2(0.2, -0.14), Vector2(0.5, -0.34), Vector2(0.76, -0.42)], 0.06, true); pen.line([Vector2(-0.2, -0.14), Vector2(-0.5, -0.34), Vector2(-0.76, -0.42)], 0.06, true)
			pen.line([Vector2(0.18, 0.06), Vector2(0.44, -0.06), Vector2(0.66, -0.12)], 0.06, true); pen.line([Vector2(-0.18, 0.06), Vector2(-0.44, -0.06), Vector2(-0.66, -0.12)], 0.06, true)
			pen.line([Vector2(0.14, 0.24), Vector2(0.34, 0.18), Vector2(0.48, 0.12)], 0.06, true); pen.line([Vector2(-0.14, 0.24), Vector2(-0.34, 0.18), Vector2(-0.48, 0.12)], 0.06, true)
		"viking":
			pen.pair([Vector2(0.44, -0.2), Vector2(0.66, -0.24), Vector2(0.8, -0.5), Vector2(0.76, -0.92), Vector2(0.98, -0.5), Vector2(0.88, -0.06), Vector2(0.5, 0.1)])
			pen.both([Vector2(0, -0.7), Vector2(0.3, -0.62), Vector2(0.5, -0.3), Vector2(0.52, 0.08), Vector2(0, 0.08)])
			pen.line([Vector2(-0.52, -0.08), Vector2(0.52, -0.08)], 0.1, true)
			pen.line([Vector2(0, -0.66), Vector2(0, -0.12)], 0.08, true)
			pen.both([Vector2(0, 0), Vector2(0.12, 0.04), Vector2(0.08, 0.34), Vector2(0, 0.4)])
			pen.pair([Vector2(0.16, 0.12), Vector2(0.5, 0.12), Vector2(0.48, 0.5), Vector2(0.24, 0.94), Vector2(0.08, 0.98), Vector2(0.1, 0.5)])
			pen.dots(Vector2(0.27, 0.24), 0.07, true)
			pen.both([Vector2(0, 0.46), Vector2(0.22, 0.4), Vector2(0.18, 0.56), Vector2(0, 0.6)], true)
		"spartan":
			var crest := []
			for a in range(-200, 21, 14):
				crest.append(Vector2.from_angle(deg_to_rad(a)) * Vector2(0.62, 0.72) + Vector2(-0.12, -0.12))
			pen.line(crest, 0.24)
			pen.shape([Vector2(-0.52, 0.1), Vector2(-0.46, -0.3), Vector2(-0.16, -0.52), Vector2(0.2, -0.5), Vector2(0.46, -0.26), Vector2(0.52, 0.06), Vector2(0.5, 0.36), Vector2(0.44, 0.9), Vector2(0.2, 0.8), Vector2(0.24, 0.42), Vector2(0.1, 0.34), Vector2(0.04, 0.5), Vector2(-0.06, 0.9), Vector2(-0.44, 0.7)])
			pen.shape([Vector2(0.1, 0.04), Vector2(0.48, 0), Vector2(0.46, 0.2), Vector2(0.24, 0.22)], true)
			pen.line(crest.map(func(p): return p * 0.98), 0.05, true)
		"pirate":
			pen.line([Vector2(-0.8, 0.48), Vector2(0.8, 0.94)], 0.13); pen.line([Vector2(0.8, 0.48), Vector2(-0.8, 0.94)], 0.13)
			pen.line([Vector2(0.72, 0.46), Vector2(0.84, 0.52)], 0.13); pen.line([Vector2(-0.72, 0.46), Vector2(-0.84, 0.52)], 0.13)
			pen.dot(Vector2(0, 0.12), 0.46)
			pen.both([Vector2(0, 0.4), Vector2(0.26, 0.4), Vector2(0.24, 0.72), Vector2(0, 0.76)])
			pen.both([Vector2(0, -0.92), Vector2(0.3, -0.82), Vector2(0.5, -0.5), Vector2(0.95, -0.36), Vector2(0.86, -0.12), Vector2(0.5, -0.2), Vector2(0, -0.24)])
			pen.both([Vector2(0, -0.72), Vector2(0.12, -0.6), Vector2(0, -0.46)], true)
			pen.dot(Vector2(0.18, 0.12), 0.13, true)
			pen.shape([Vector2(-0.36, 0), Vector2(-0.06, 0.02), Vector2(-0.1, 0.24), Vector2(-0.3, 0.24)], true)
			pen.line([Vector2(-0.42, -0.1), Vector2(0.4, 0.04)], 0.05, true)
			pen.both([Vector2(0, 0.3), Vector2(0.07, 0.42), Vector2(0, 0.42)], true)
			pen.line([Vector2(-0.08, 0.58), Vector2(-0.08, 0.74)], 0.04, true)
			pen.line([Vector2(0.08, 0.58), Vector2(0.08, 0.74)], 0.04, true)
		"ninja":
			pen.dot(Vector2(0, 0.02), 0.7)
			pen.shape([Vector2(0.56, -0.3), Vector2(0.95, -0.6), Vector2(0.86, -0.26), Vector2(0.98, -0.02), Vector2(0.62, -0.06)])
			pen.both([Vector2(0, -0.2), Vector2(0.54, -0.24), Vector2(0.56, 0.04), Vector2(0.3, 0.12), Vector2(0, 0.08)], true)
			pen.pair([Vector2(0.08, -0.06), Vector2(0.42, -0.16), Vector2(0.36, 0.04), Vector2(0.16, 0.04)])
			pen.dots(Vector2(0.26, -0.05), 0.05, true)
			pen.line([Vector2(-0.6, -0.34), Vector2(0.6, -0.34)], 0.06, true)
		"samurai":
			pen.pair([Vector2(0.06, -0.52), Vector2(0.3, -0.62), Vector2(0.62, -0.96), Vector2(0.5, -0.52), Vector2(0.14, -0.3)])
			pen.both([Vector2(0, -0.62), Vector2(0.32, -0.54), Vector2(0.5, -0.24), Vector2(0.92, 0.1), Vector2(0.84, 0.36), Vector2(0.52, 0.18), Vector2(0.5, 0.36), Vector2(0.3, 0.86), Vector2(0, 0.92)])
			pen.both([Vector2(0, -0.1), Vector2(0.44, -0.14), Vector2(0.42, 0.14), Vector2(0.12, 0.2), Vector2(0, 0.12)], true)
			pen.pair([Vector2(0.1, 0.02), Vector2(0.34, -0.06), Vector2(0.3, 0.08)])
			pen.both([Vector2(0, 0.44), Vector2(0.28, 0.38), Vector2(0.2, 0.62), Vector2(0, 0.66)], true)
			pen.line([Vector2(-0.44, -0.26), Vector2(0.44, -0.26)], 0.05, true)
		"cowboy":
			pen.both([Vector2(0, -0.7), Vector2(0.12, -0.78), Vector2(0.34, -0.74), Vector2(0.44, -0.2), Vector2(0.7, -0.22), Vector2(0.97, -0.44), Vector2(0.86, 0), Vector2(0.5, 0.16), Vector2(0, 0.2)])
			pen.line([Vector2(-0.42, -0.18), Vector2(0.42, -0.18)], 0.1, true)
			pen.both([Vector2(0, 0.26), Vector2(0.4, 0.24), Vector2(0.36, 0.6), Vector2(0.18, 0.9), Vector2(0, 0.95)])
			pen.both([Vector2(0, 0.5), Vector2(0.4, 0.36), Vector2(0.36, 0.62), Vector2(0.18, 0.9), Vector2(0, 0.96)], true)
			pen.both([Vector2(0, 0.58), Vector2(0.33, 0.44), Vector2(0.28, 0.66), Vector2(0.14, 0.84), Vector2(0, 0.88)])
			pen.dots(Vector2(0.18, 0.36), 0.055, true)
		"trident":
			pen.line([Vector2(0, 0.92), Vector2(0, -0.4)], 0.13)
			pen.shape([Vector2(-0.13, -0.5), Vector2(0, -0.96), Vector2(0.13, -0.5)])
			pen.line([Vector2(0, 0.06), Vector2(0.36, 0), Vector2(0.48, -0.24), Vector2(0.48, -0.46)], 0.12); pen.line([Vector2(0, 0.06), Vector2(-0.36, 0), Vector2(-0.48, -0.24), Vector2(-0.48, -0.46)], 0.12)
			pen.pair([Vector2(0.35, -0.42), Vector2(0.52, -0.82), Vector2(0.61, -0.42)])
			pen.line([Vector2(-0.16, 0.3), Vector2(0.16, 0.3)], 0.12)
		"arrows":
			pen.line([Vector2(-0.6, 0.66), Vector2(0.56, -0.6)], 0.09); pen.line([Vector2(0.6, 0.66), Vector2(-0.56, -0.6)], 0.09)
			pen.pair([Vector2(0.38, -0.56), Vector2(0.84, -0.88), Vector2(0.62, -0.38)])
			pen.pair([Vector2(-0.5, 0.38), Vector2(-0.8, 0.56), Vector2(-0.92, 0.92), Vector2(-0.6, 0.8), Vector2(-0.38, 0.56)])
			pen.line([Vector2(-0.86, 0.86), Vector2(-0.56, 0.56)], 0.05, true); pen.line([Vector2(0.86, 0.86), Vector2(0.56, 0.56)], 0.05, true)
			pen.dot(Vector2.ZERO, 0.12)
		"cannon":
			pen.shape([Vector2(-0.86, 0), Vector2(-0.72, -0.26), Vector2(0.6, -0.74), Vector2(0.72, -0.8), Vector2(0.9, -0.36), Vector2(0.78, -0.3), Vector2(-0.4, 0.3), Vector2(-0.74, 0.26)])
			pen.dot(Vector2(-0.2, 0.42), 0.42)
			pen.dot(Vector2(-0.2, 0.42), 0.28, true)
			pen.dot(Vector2(-0.2, 0.42), 0.1)
			for k in 6:
				pen.line([Vector2(-0.2, 0.42), Vector2(-0.2, 0.42) + Vector2.from_angle(k * PI / 3) * 0.34], 0.07)
			pen.line([Vector2(0.5, -0.68), Vector2(0.68, -0.28)], 0.06, true)
			pen.dot(Vector2(0.66, 0.56), 0.2)
			pen.dot(Vector2(-0.88, 0.02), 0.1)
		"castle":
			pen.both([Vector2(0, -0.5), Vector2(0.14, -0.5), Vector2(0.14, -0.32), Vector2(0.3, -0.32), Vector2(0.3, 0.84), Vector2(0, 0.84)])
			pen.pair([Vector2(0.36, -0.86), Vector2(0.5, -0.86), Vector2(0.5, -0.7), Vector2(0.6, -0.7), Vector2(0.6, -0.86), Vector2(0.74, -0.86), Vector2(0.74, -0.7), Vector2(0.82, -0.7), Vector2(0.82, -0.86), Vector2(0.94, -0.86), Vector2(0.94, -0.4), Vector2(0.86, -0.3), Vector2(0.86, 0.84), Vector2(0.4, 0.84), Vector2(0.4, -0.3), Vector2(0.36, -0.4)])
			pen.both([Vector2(0, 0.2), Vector2(0.12, 0.26), Vector2(0.18, 0.44), Vector2(0.18, 0.86), Vector2(0, 0.86)], true)
			pen.line([Vector2(-0.63, -0.1), Vector2(-0.63, 0.1)], 0.12, true)
			pen.line([Vector2(0.63, -0.1), Vector2(0.63, 0.1)], 0.12, true)
		"ship":
			pen.shape([Vector2(-0.95, 0.34), Vector2(-0.7, 0.4), Vector2(0.62, 0.4), Vector2(0.95, 0.2), Vector2(0.66, 0.84), Vector2(-0.6, 0.84)])
			pen.line([Vector2(-0.3, 0.36), Vector2(-0.3, -0.8)], 0.08)
			pen.line([Vector2(0.3, 0.36), Vector2(0.3, -0.9)], 0.08)
			pen.shape([Vector2(-0.62, -0.66), Vector2(-0, -0.6), Vector2(0.06, -0.2), Vector2(-0.02, 0.16), Vector2(-0.66, 0.2), Vector2(-0.52, -0.2)])
			pen.shape([Vector2(0.06, -0.78), Vector2(0.64, -0.7), Vector2(0.76, -0.24), Vector2(0.62, 0.16), Vector2(0.04, 0.18), Vector2(0.18, -0.3)])
			pen.shape([Vector2(0.3, -0.98), Vector2(0.62, -0.92), Vector2(0.3, -0.84)])
			pen.line([Vector2(-0.66, 0.56), Vector2(0.66, 0.54)], 0.05, true)
		"jet":
			pen.both([Vector2(0, -0.97), Vector2(0.1, -0.7), Vector2(0.13, -0.34), Vector2(0.92, 0.24), Vector2(0.92, 0.42), Vector2(0.16, 0.24), Vector2(0.13, 0.56), Vector2(0.4, 0.78), Vector2(0.4, 0.9), Vector2(0, 0.82)])
			pen.both([Vector2(0, -0.7), Vector2(0.05, -0.56), Vector2(0, -0.34)], true)
			pen.line([Vector2(0.3, 0.02), Vector2(0.3, 0.26)], 0.05, true); pen.line([Vector2(-0.3, 0.02), Vector2(-0.3, 0.26)], 0.05, true)
		"train":
			pen.both([Vector2(0, -0.72), Vector2(0.36, -0.68), Vector2(0.54, -0.4), Vector2(0.56, 0.3), Vector2(0, 0.34)])
			pen.dot(Vector2(0, -0.2), 0.3, true)
			pen.dot(Vector2(0, -0.2), 0.2)
			pen.both([Vector2(0, -0.96), Vector2(0.16, -0.96), Vector2(0.12, -0.7), Vector2(0, -0.7)])
			pen.pair([Vector2(0, 0.4), Vector2(0.62, 0.36), Vector2(0.86, 0.9), Vector2(0, 0.9)])
			pen.line([Vector2(0.12, 0.46), Vector2(0.18, 0.84)], 0.06, true); pen.line([Vector2(-0.12, 0.46), Vector2(-0.18, 0.84)], 0.06, true)
			pen.line([Vector2(0.34, 0.46), Vector2(0.5, 0.84)], 0.06, true); pen.line([Vector2(-0.34, 0.46), Vector2(-0.5, 0.84)], 0.06, true)
			pen.dots(Vector2(0.46, 0.18), 0.08, true)
		"target":
			pen.ring(Vector2.ZERO, 0.66, 0.15)
			pen.dot(Vector2(0, 0), 0.26)
			pen.dot(Vector2(0, 0), 0.1, true)
			pen.line([Vector2(0.52, 0), Vector2(0.92, 0)], 0.14)
			pen.line([Vector2(-0.52, 0), Vector2(-0.92, 0)], 0.14)
			pen.line([Vector2(0, 0.52), Vector2(0, 0.92)], 0.14)
			pen.line([Vector2(0, -0.52), Vector2(0, -0.92)], 0.14)
		"volcano":
			pen.shape([Vector2(-0.95, 0.86), Vector2(-0.5, 0.3), Vector2(-0.26, -0.18), Vector2(0.26, -0.18), Vector2(0.5, 0.3), Vector2(0.95, 0.86)])
			pen.shape([Vector2(-0.2, -0.2), Vector2(0.2, -0.2), Vector2(0.24, 0.12), Vector2(0.1, 0.02), Vector2(0.06, 0.36), Vector2(-0.06, 0.1), Vector2(-0.18, 0.24)], true)
			pen.line([Vector2(0, -0.32), Vector2(0, -0.8)], 0.13)
			pen.line([Vector2(-0.16, -0.34), Vector2(-0.4, -0.7)], 0.12)
			pen.line([Vector2(0.16, -0.34), Vector2(0.4, -0.7)], 0.12)
			pen.dot(Vector2(-0.6, -0.56), 0.09)
			pen.dot(Vector2(0.6, -0.56), 0.09)
			pen.dot(Vector2(0.18, -0.92), 0.07)
		"storm":
			pen.dot(Vector2(-0.42, -0.2), 0.34)
			pen.dot(Vector2(0.06, -0.44), 0.44)
			pen.dot(Vector2(0.52, -0.16), 0.32)
			pen.shape([Vector2(-0.5, -0.3), Vector2(0.5, -0.3), Vector2(0.56, 0.16), Vector2(-0.46, 0.14)])
			pen.shape([Vector2(0.1, -0.06), Vector2(-0.34, 0.52), Vector2(-0.06, 0.5), Vector2(-0.2, 0.98), Vector2(0.36, 0.32), Vector2(0.06, 0.34), Vector2(0.3, -0.06)], true)
			pen.shape([Vector2(0.1, 0.04), Vector2(-0.2, 0.44), Vector2(0.04, 0.42), Vector2(-0.06, 0.78), Vector2(0.24, 0.4), Vector2(-0.02, 0.42), Vector2(0.24, 0.04)])
		"planet":
			pen.dot(Vector2(0, 0), 0.54)
			var band := []
			for a in range(-20, 201, 10):
				band.append((Vector2.from_angle(deg_to_rad(a)) * Vector2(0.92, 0.26)).rotated(-0.4))
			pen.line(band, 0.22, true)
			pen.line(band, 0.11)
			pen.dot(Vector2(-0.2, -0.28), 0.09, true)
			pen.dot(Vector2(0.14, -0.34), 0.06, true)
			pen.dot(Vector2(0.76, 0.62), 0.1)
		"hurricane":
			for s in [0.0, PI]:
				var arm := []
				for k in 12:
					arm.append(Vector2.from_angle(-0.5 + k * 0.24 + s) * (0.93 - k * 0.045))
				pen.line(arm, 0.17)
			pen.dot(Vector2(0, 0), 0.5)
			pen.dot(Vector2(0, 0), 0.2, true)
		"sword":
			pen.both([Vector2(0, -0.98), Vector2(0.13, -0.76), Vector2(0.11, 0.32), Vector2(0, 0.32)])
			pen.line([Vector2(-0.4, 0.36), Vector2(0.4, 0.36)], 0.13)
			pen.line([Vector2(0, 0.4), Vector2(0, 0.76)], 0.13)
			pen.dot(Vector2(0, 0.84), 0.13)
			pen.line([Vector2(0, -0.7), Vector2(0, 0.24)], 0.04, true)
		"torch":
			pen.shape([Vector2(0.02, -0.96), Vector2(0.18, -0.62), Vector2(0.36, -0.46), Vector2(0.34, -0.1), Vector2(0.2, 0.06), Vector2(-0.2, 0.06), Vector2(-0.36, -0.1), Vector2(-0.34, -0.44), Vector2(-0.18, -0.4), Vector2(-0.14, -0.68)])
			pen.shape([Vector2(0.02, -0.46), Vector2(0.14, -0.22), Vector2(0.08, -0.04), Vector2(-0.08, -0.04), Vector2(-0.14, -0.2)], true)
			pen.both([Vector2(0, 0.1), Vector2(0.36, 0.1), Vector2(0.3, 0.28), Vector2(0, 0.28)])
			pen.both([Vector2(0, 0.32), Vector2(0.2, 0.32), Vector2(0.09, 0.97), Vector2(0, 0.97)])
		"compass":
			pen.ring(Vector2.ZERO, 0.8, 0.12)
			for k in 4:
				pen.shape([Vector2(-0.15, -0.15), Vector2(0, -0.74), Vector2(0.15, -0.15), Vector2(0, 0)].map(func(p): return p.rotated(k * PI / 2)))
			for k in 4:
				pen.shape([Vector2(-0.1, -0.16), Vector2(0, -0.46), Vector2(0.1, -0.16), Vector2(0, 0)].map(func(p): return p.rotated(PI / 4 + k * PI / 2)))
			pen.dot(Vector2(0, 0), 0.08, true)

## Turns a logo into simple steps to draw, about 2 units wide.
class Pen:
	enum { MAIN, HOLE, SHADE, EDGE }
	const AROUND := 0.075        ## width of the dark edge

	var steps := []
	var edge := false            ## only the dark edge around the logo, not the logo
	var dark := PackedVector2Array()   ## everything on the side away from the light

	func _init(edge_only: bool, away: Vector2) -> void:
		edge = edge_only
		if away != Vector2.ZERO:
			var way := away.normalized()
			var along := way.orthogonal() * 3
			dark = PackedVector2Array([along, -along, -along + way * 3, along + way * 3])

	## Shading goes on after everything it covers, so no seams show where two shapes overlap.
	func in_order() -> Array:
		var out := []
		var later := []
		for s in steps:
			if s.tint == SHADE:
				later.append(s)
				continue
			if s.tint == HOLE:
				out.append_array(later)
				later = []
			out.append(s)
		return out + later

	func shape(pts: Array, cut := false) -> void:
		if edge and cut:
			return
		_fill(_rounded(PackedVector2Array(pts)), cut)

	## Takes the points off the corners, so nothing looks cut out with scissors.
	func _rounded(p: PackedVector2Array) -> PackedVector2Array:
		var out := PackedVector2Array()
		for i in p.size():
			var a := p[i - 1]
			var b := p[i]
			var d := p[(i + 1) % p.size()]
			var before := b.move_toward(a, minf(0.055, b.distance_to(a) * 0.3))
			var after := b.move_toward(d, minf(0.055, b.distance_to(d) * 0.3))
			out.append(before)
			out.append((before + after) / 4 + b / 2)
			out.append(after)
		return out

	func _fill(p: PackedVector2Array, cut: bool) -> void:
		_add_shape(p, EDGE if edge else (HOLE if cut else MAIN), AROUND * 2 if edge else 0.0)
		if not edge and not cut:
			for part in Geometry2D.intersect_polygons(p, dark):
				_add_shape(part, SHADE, 0.0)

	func _add_shape(p: PackedVector2Array, tint: int, wide: float) -> void:
		var cut_up := Geometry2D.triangulate_polygon(p)
		if cut_up:
			steps.append({"pts": p, "cut_up": cut_up, "tint": tint, "wide": wide})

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
		if edge or cut:
			if not (edge and cut):
				steps.append({"pts": PackedVector2Array([p]), "tint": EDGE if edge else HOLE, "wide": size + (AROUND if edge else 0.0)})
			return
		var round := PackedVector2Array()
		for i in 32:
			round.append(p + Vector2.from_angle((i + 0.5) * TAU / 32) * size)
		_fill(round, false)

	func dots(p: Vector2, size: float, cut := false) -> void:
		dot(p, size, cut)
		dot(Vector2(-p.x, p.y), size, cut)

	func ring(p: Vector2, size: float, wide: float) -> void:
		var pts := []
		for i in 33:
			pts.append(p + Vector2.from_angle(i * TAU / 32) * size)
		line(pts, wide)

	func line(pts: Array, wide: float, cut := false) -> void:
		if edge and cut:
			return
		var path := PackedVector2Array(pts)
		_add_line(path, path, wide + (AROUND * 2 if edge else 0.0), EDGE if edge else (HOLE if cut else MAIN))
		if not edge and not cut:
			for part in Geometry2D.intersect_polyline_with_polygon(path, dark):
				var ends := PackedVector2Array()
				for p in path:
					for q in part:
						if p.distance_to(q) < 0.001:
							ends.append(p)
							break
				if part.size() > 1 and part[0].distance_to(part[-1]) + part.size() > 2.01:
					_add_line(part, ends, wide, SHADE)

	func _add_line(path: PackedVector2Array, caps: PackedVector2Array, wide: float, tint: int) -> void:
		for p in caps:   # round ends and corners
			steps.append({"pts": PackedVector2Array([p]), "tint": tint, "wide": wide / 2})
		steps.append({"pts": path, "tint": tint, "wide": wide})
