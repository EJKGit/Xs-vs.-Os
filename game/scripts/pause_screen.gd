class_name PauseScreen
extends Control
## Stops everything until someone resumes, then counts down so nobody is caught off guard.

signal asked(on: bool)          ## the player here pressed pause or resume

const COUNT := 3.0

var left := 0.0                 ## seconds until play goes on
var words: Label
var resume: Button

func _init() -> void:
	size = Vector2(1280, 720)
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void:
	words = UI.label(self, "", 64, Rect2(340, 230, 600, 100))
	resume = UI.button("Resume", func(): _ask(false), 22)
	resume.position = Vector2(520, 370)
	resume.size = Vector2(240, 58)
	add_child(resume)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.07, 0.06, 0.72))

func _ask(on: bool) -> void:
	asked.emit(on)
	turn(on)

## Pauses, or starts the countdown to go on.
func turn(on: bool) -> void:
	if on:
		left = 0
		visible = true
		get_tree().paused = true
		words.text = "Paused"
		resume.visible = true
	elif visible and left <= 0:
		left = COUNT
		resume.visible = false

func stop_now() -> void:
	left = 0
	visible = false
	get_tree().paused = false

func _process(delta: float) -> void:
	if left > 0:
		left -= delta
		words.text = str(ceili(left))
		if left <= 0:
			stop_now()

func _input(e: InputEvent) -> void:
	if not visible or not (e is InputEventKey):
		return
	get_viewport().set_input_as_handled()   # nothing else hears keys while paused
	if e.pressed and not e.echo and e.physical_keycode == KEY_ESCAPE:
		_ask(left > 0)   # pressing it again during the countdown pauses again
