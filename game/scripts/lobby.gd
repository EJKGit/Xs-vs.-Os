class_name Lobby
extends Control
## Make a room and share its code, or type in the code you were given.

signal back

var link: Online
var length := 180.0
var title: Label
var note: Label
var room: Label
var entry: LineEdit
var row: HBoxContainer
var make: Button
var join_button: Button
var leave: Button

func _init(l: Online, quarter: float) -> void:
	link = l
	length = quarter
	size = Vector2(1280, 720)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), TitleScreen.BOARD)

func _ready() -> void:
	title = UI.label(self, "Online", 30, Rect2(340, 90, 600, 44))
	UI.label(self, "Quarter length", 15, Rect2(340, 168, 600, 24))
	row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	row.position = Vector2(340, 196)
	row.size = Vector2(600, 42)
	add_child(row)
	make = UI.button("Create Room", func(): link.create(length), 20)
	make.position = Vector2(500, 256)
	make.size = Vector2(280, 56)
	add_child(make)
	room = UI.label(self, "", 64, Rect2(340, 176, 600, 90))
	UI.label(self, "or join one", 15, Rect2(340, 352, 600, 24)).name = "Or"
	entry = LineEdit.new()
	entry.placeholder_text = "Code"
	entry.max_length = 4
	entry.alignment = HORIZONTAL_ALIGNMENT_CENTER
	entry.add_theme_font_size_override("font_size", 26)
	entry.position = Vector2(500, 386)
	entry.size = Vector2(134, 56)
	entry.text_changed.connect(func(t: String):
		var at := entry.caret_column
		entry.text = t.to_upper()
		entry.caret_column = at
		join_button.disabled = t.length() < 4)
	entry.text_submitted.connect(func(t: String): if t.length() == 4: link.join(t))
	add_child(entry)
	join_button = UI.button("Join", func(): link.join(entry.text), 20)
	join_button.position = Vector2(646, 386)
	join_button.size = Vector2(134, 56)
	join_button.disabled = true
	add_child(join_button)
	note = UI.label(self, "", 18, Rect2(340, 478, 600, 30))
	leave = UI.button("Back", back.emit, 18, false)
	leave.position = Vector2(560, 540)
	leave.size = Vector2(160, 46)
	add_child(leave)
	link.changed.connect(_show)
	_lengths()
	_show()

func _lengths() -> void:
	for c in row.get_children():
		row.remove_child(c)
		c.queue_free()
	for n in [2, 3, 5, 10, 15]:
		var b := UI.button("%d min" % n, func():
			length = n * 60.0
			_lengths(), 15, n * 60.0 == length)
		b.custom_minimum_size = Vector2(84, 38)
		row.add_child(b)

func _show() -> void:
	note.text = link.note
	var made := link.hosting and link.code != ""
	room.text = link.code if made else ""
	for c in get_children():
		if c != title and c != note and c != room and c != leave:
			c.visible = not made
	if made:
		title.text = "Your room code"
	else:
		title.text = "Online"
	make.disabled = link.waiting > 0
