extends CharacterBody3D
## Auto guidabile in terza persona: fisica di guida arcade (modello bici
## semplificato), telecamera inseguimento, comandi tastiera e touch.

const MAX_SPEED := 32.0
const REVERSE_MAX_SPEED := 8.0
const ACCELERATION := 7.0
const BRAKING := 12.0
const ROLLING_RESISTANCE := 1.5
const MAX_STEERING := 0.5
const WHEELBASE := 2.7
const WHEEL_RADIUS := 0.35
const GRAVITY := 9.8
const MOUSE_SENSITIVITY := 0.0025

@onready var camera_pivot: Node3D = $CameraPivot
@onready var camera: Camera3D = $CameraPivot/Camera3D
@onready var wheel_fl: Node3D = $FL
@onready var wheel_fr: Node3D = $FR

var touch_move := Vector2.ZERO
var touch_jump := false
var touch_sprint := false

var pitch := -0.12
var speed := 0.0

var _steer := 0.0
var _wheel_spins: Array[Node3D] = []


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_build_visual()


func apply_look(rel: Vector2) -> void:
	camera_pivot.rotate_y(-rel.x * MOUSE_SENSITIVITY)
	pitch = clampf(pitch - rel.y * MOUSE_SENSITIVITY, -0.9, 0.35)
	camera.rotation.x = pitch


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		apply_look(event.relative)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	var throttle := 0.0
	var steer_target := 0.0
	var handbrake := false
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		throttle += 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		throttle -= 1.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		steer_target += 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		steer_target -= 1.0
	if Input.is_physical_key_pressed(KEY_SPACE):
		handbrake = true
	if touch_move.length_squared() > 0.01:
		throttle = -touch_move.y
		steer_target = -touch_move.x
	if touch_jump:
		handbrake = true

	if throttle > 0.01:
		if speed < -0.5:
			speed = move_toward(speed, 0.0, BRAKING * delta)
		else:
			speed = minf(speed + ACCELERATION * throttle * delta, MAX_SPEED)
	elif throttle < -0.01:
		if speed > 0.5:
			speed = maxf(speed - BRAKING * delta, -REVERSE_MAX_SPEED)
		else:
			speed = maxf(speed + throttle * ACCELERATION * 0.5 * delta, -REVERSE_MAX_SPEED)
	else:
		speed = move_toward(speed, 0.0, ROLLING_RESISTANCE * delta)
	if handbrake:
		speed = move_toward(speed, 0.0, BRAKING * 1.3 * delta)

	_steer = lerpf(_steer, steer_target, minf(1.0, 6.0 * delta))
	var speed_factor := clampf(1.0 - absf(speed) / 28.0, 0.18, 1.0)
	var steer_angle := _steer * MAX_STEERING * speed_factor
	if absf(speed) > 0.1:
		rotate_y(steer_angle * speed / WHEELBASE * delta)

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	var forward := -global_transform.basis.z
	velocity.x = forward.x * speed
	velocity.z = forward.z * speed
	move_and_slide()
	if is_on_wall():
		speed *= 0.5

	wheel_fl.rotation.y = steer_angle
	wheel_fr.rotation.y = steer_angle
	for spin in _wheel_spins:
		spin.rotation.x -= speed / WHEEL_RADIUS * delta


func _build_visual() -> void:
	var visual := Node3D.new()
	visual.name = "Visual"
	add_child(visual)
	var body_color := Color(0.65, 0.08, 0.06)
	_add_box(visual, Vector3(1.8, 0.55, 4.2), Vector3(0.0, 0.55, 0.0), body_color, 0.55, 0.3)
	_add_box(visual, Vector3(1.62, 0.5, 2.1), Vector3(0.0, 1.05, 0.25), Color(0.04, 0.07, 0.09), 0.8, 0.08)
	_add_box(visual, Vector3(1.66, 0.08, 2.2), Vector3(0.0, 1.32, 0.25), body_color, 0.55, 0.3)
	_add_box(visual, Vector3(0.35, 0.16, 0.06), Vector3(-0.6, 0.62, -2.11), Color(1.0, 0.95, 0.8), 0.2, 0.2, true)
	_add_box(visual, Vector3(0.35, 0.16, 0.06), Vector3(0.6, 0.62, -2.11), Color(1.0, 0.95, 0.8), 0.2, 0.2, true)
	_add_box(visual, Vector3(0.35, 0.14, 0.06), Vector3(-0.6, 0.62, 2.11), Color(0.8, 0.05, 0.02), 0.2, 0.2, true)
	_add_box(visual, Vector3(0.35, 0.14, 0.06), Vector3(0.6, 0.62, 2.11), Color(0.8, 0.05, 0.02), 0.2, 0.2, true)
	for wheel in [wheel_fl, wheel_fr, $RL, $RR]:
		var spin := Node3D.new()
		wheel.add_child(spin)
		_wheel_spins.append(spin)
		var tire := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = WHEEL_RADIUS
		cyl.bottom_radius = WHEEL_RADIUS
		cyl.height = 0.25
		tire.mesh = cyl
		tire.rotation.z = PI * 0.5
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.05, 0.05, 0.05)
		mat.roughness = 0.9
		tire.material_override = mat
		spin.add_child(tire)


func _add_box(parent: Node3D, size: Vector3, pos: Vector3, col: Color, metallic: float, roughness: float, emissive := false) -> void:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.metallic = metallic
	mat.roughness = roughness
	if emissive:
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 1.5
	mi.material_override = mat
	parent.add_child(mi)
