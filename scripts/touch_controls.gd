extends Control
## Comandi touch per telefono: joystick virtuale a sinistra, swipe per guardare
## a destra, pulsanti SALTA e CORRI in basso a destra.
## L'interfaccia resta nascosta fino al primo tocco, quindi non disturba su PC.

const JOY_RADIUS := 70.0
const BUTTON_RADIUS := 52.0
const LOOK_SENSITIVITY := 1.2

var player: Node

var touch_active := false
var driving := false
var joystick_index := -1
var joystick_origin := Vector2.ZERO
var joystick_vec := Vector2.ZERO
var look_index := -1
var look_last := Vector2.ZERO
var jump_index := -1
var sprint_index := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _jump_center() -> Vector2:
	var s := get_viewport_rect().size
	return Vector2(s.x - 100.0, s.y - 100.0)


func _sprint_center() -> Vector2:
	var s := get_viewport_rect().size
	return Vector2(s.x - 220.0, s.y - 100.0)


func _input(event: InputEvent) -> void:
	if player == null:
		return
	if event is InputEventScreenTouch:
		_on_touch(event)
	elif event is InputEventScreenDrag:
		_on_drag(event)


func _on_touch(event: InputEventScreenTouch) -> void:
	touch_active = true
	if event.pressed:
		if event.position.distance_to(_jump_center()) <= BUTTON_RADIUS:
			jump_index = event.index
		elif not driving and event.position.distance_to(_sprint_center()) <= BUTTON_RADIUS:
			sprint_index = event.index
		elif event.position.x < get_viewport_rect().size.x * 0.35 and joystick_index == -1:
			joystick_index = event.index
			joystick_origin = event.position
			joystick_vec = Vector2.ZERO
		elif look_index == -1:
			look_index = event.index
			look_last = event.position
	else:
		if event.index == joystick_index:
			joystick_index = -1
			joystick_vec = Vector2.ZERO
		elif event.index == look_index:
			look_index = -1
		elif event.index == jump_index:
			jump_index = -1
		elif event.index == sprint_index:
			sprint_index = -1
	_sync_player()
	queue_redraw()


func _on_drag(event: InputEventScreenDrag) -> void:
	if event.index == joystick_index:
		joystick_vec = ((event.position - joystick_origin) / JOY_RADIUS).limit_length(1.0)
	elif event.index == look_index:
		player.apply_look((event.position - look_last) * LOOK_SENSITIVITY)
		look_last = event.position
	_sync_player()
	queue_redraw()


func _sync_player() -> void:
	player.touch_move = joystick_vec
	player.touch_jump = jump_index >= 0
	player.touch_sprint = sprint_index >= 0


func _draw() -> void:
	if not touch_active:
		return
	if joystick_index >= 0:
		draw_circle(joystick_origin, JOY_RADIUS, Color(1.0, 1.0, 1.0, 0.15))
		draw_circle(joystick_origin + joystick_vec * JOY_RADIUS, 30.0, Color(1.0, 1.0, 1.0, 0.45))
	if not driving:
		_draw_button(_sprint_center(), "CORRI")
	_draw_button(_jump_center(), "FRENO" if driving else "SALTA")


func _draw_button(center: Vector2, text: String) -> void:
	draw_circle(center, BUTTON_RADIUS, Color(1.0, 1.0, 1.0, 0.18))
	draw_circle(center, BUTTON_RADIUS, Color(1.0, 1.0, 1.0, 0.35), false, 2.0)
	var font := ThemeDB.fallback_font
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, 20)
	draw_string(font, center + Vector2(-text_size.x * 0.5, text_size.y * 0.35), text,
		HORIZONTAL_ALIGNMENT_CENTER, -1, 20, Color.WHITE)
