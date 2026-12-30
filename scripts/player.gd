extends CharacterBody3D

const SPEED := 6.0
const SPRINT_MULTIPLIER := 1.8
const JUMP_VELOCITY := 4.5
const GRAVITY := 9.8
const MOUSE_SENSITIVITY := 0.0025

@onready var camera_pivot: Node3D = $CameraPivot
@onready var camera: Camera3D = $CameraPivot/Camera3D
@onready var visual: MeshInstance3D = $Visual

var pitch := -0.2

var touch_move := Vector2.ZERO
var touch_jump := false
var touch_sprint := false


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func apply_look(rel: Vector2) -> void:
	camera_pivot.rotate_y(-rel.x * MOUSE_SENSITIVITY)
	pitch = clampf(pitch - rel.y * MOUSE_SENSITIVITY, -1.1, 0.4)
	camera.rotation.x = pitch


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		apply_look(event.relative)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif Input.is_physical_key_pressed(KEY_SPACE) or touch_jump:
		velocity.y = JUMP_VELOCITY

	var input_dir := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W):
		input_dir.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S):
		input_dir.y += 1.0
	if Input.is_physical_key_pressed(KEY_A):
		input_dir.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D):
		input_dir.x += 1.0
	input_dir = input_dir.normalized()
	if touch_move.length_squared() > 0.01:
		input_dir = touch_move.limit_length(1.0)

	var speed := SPEED
	if Input.is_physical_key_pressed(KEY_SHIFT) or touch_sprint:
		speed *= SPRINT_MULTIPLIER

	var direction := Vector3.ZERO
	if input_dir != Vector2.ZERO:
		direction = camera_pivot.global_transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)
		direction.y = 0.0
		direction = direction.normalized()
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
		var target_yaw := atan2(-direction.x, -direction.z)
		visual.rotation.y = lerp_angle(visual.rotation.y, target_yaw, minf(1.0, 12.0 * delta))
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed * 2.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, speed * 2.0 * delta)

	move_and_slide()
