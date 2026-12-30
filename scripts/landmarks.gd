extends RefCounted
## Recreates Teano landmarks as simplified 3D models from data/landmarks.json.
## Positions come from OpenStreetMap; shapes are inspired by photos on
## Wikimedia Commons (e.g. the bell tower of Santa Caterina monastery).

const STONE := Color(0.82, 0.76, 0.64)
const STONE_DARK := Color(0.68, 0.62, 0.52)
const ROOF := Color(0.60, 0.26, 0.16)
const GLASS := Color(0.10, 0.14, 0.20)
const BRONZE := Color(0.30, 0.25, 0.18)
const BRICK := Color(0.55, 0.35, 0.25)


static func build(parent: Node3D, landmarks: Array) -> void:
	for lm in landmarks:
		var pos := Vector3(lm.get("x", 0.0), 0.0, lm.get("z", 0.0))
		var root := Node3D.new()
		root.name = "Landmark"
		root.position = pos
		root.rotation.y = atan2(pos.x, pos.z)
		parent.add_child(root)
		var kind := str(lm.get("kind", ""))
		var big := bool(lm.get("big", false))
		match kind:
			"church":
				_church(root, big)
			"theater":
				_theater(root)
			"gate":
				_gate(root)
			"monument":
				_monument(root)
			"ruins":
				_ruins(root)
		var label_h := 14.0
		if kind == "church":
			label_h = 36.0 if big else 24.0
		elif kind == "gate":
			label_h = 18.0
		elif kind == "monument":
			label_h = 15.0
		_label(root, str(lm.get("name", "")), label_h)


static func _church(parent: Node3D, big: bool) -> void:
	var s := 1.35 if big else 1.0
	var nave_w := 10.0 * s
	var nave_h := 8.0 * s
	var nave_l := 20.0 * s
	_solid_box(parent, Vector3(nave_w, nave_h, nave_l), Vector3(0.0, nave_h * 0.5, 2.0 * s), STONE)
	_prism(parent, Vector3(nave_w, 3.0 * s, nave_l), Vector3(0.0, nave_h + 1.5 * s, 2.0 * s), ROOF)
	_box(parent, Vector3(nave_w, nave_h + 1.0 * s, 0.6), Vector3(0.0, (nave_h + 1.0 * s) * 0.5, -8.0 * s), STONE_DARK)
	_prism(parent, Vector3(nave_w, 2.0 * s, 0.6), Vector3(0.0, nave_h + 1.0 * s, -8.0 * s), STONE_DARK)
	_box(parent, Vector3(2.2 * s, 4.0 * s, 0.4), Vector3(0.0, 2.0 * s, -8.4 * s), GLASS)
	_cyl(parent, 1.2 * s, 0.3, Vector3(0.0, 6.5 * s, -8.4 * s), GLASS, -1.0, PI * 0.5)
	var tower_h := 18.0 * s
	var tower_pos := Vector3(nave_w * 0.5 + 1.5 * s, tower_h * 0.5, -5.0 * s)
	_solid_box(parent, Vector3(3.0 * s, tower_h, 3.0 * s), tower_pos, STONE_DARK)
	for i in 4:
		var a := i * PI * 0.5
		var arch_pos := tower_pos + Vector3(sin(a), 0.0, cos(a)) * (1.6 * s)
		arch_pos.y = tower_h * 0.75
		_box(parent, Vector3(1.4 * s, 3.0 * s, 0.3), arch_pos, GLASS, a)
	_cyl(parent, 2.4 * s, 3.0 * s, Vector3(tower_pos.x, tower_h + 1.5 * s, tower_pos.z), ROOF, 0.0)


static func _theater(parent: Node3D) -> void:
	_cyl(parent, 8.0, 0.3, Vector3(0.0, 0.15, 0.0), STONE_DARK)
	for row in 5:
		var radius := 12.0 + row * 3.0
		var h := 1.0 + row * 1.2
		for seg in 17:
			var a := deg_to_rad(-100.0 + seg * 200.0 / 16.0)
			var p := Vector3(sin(a) * radius, h * 0.5, cos(a) * radius)
			_box(parent, Vector3(4.2, h, 2.6), p, STONE, a)
	_solid_box(parent, Vector3(26.0, 9.0, 4.0), Vector3(0.0, 4.5, -15.0), STONE_DARK)
	for i in 6:
		_cyl(parent, 0.45, 6.0, Vector3(-10.0 + i * 4.0, 3.0, -12.4), STONE)
	for i in 12:
		var a := deg_to_rad(-100.0 + i * 200.0 / 11.0)
		var p := Vector3(sin(a) * 28.0, 3.0, cos(a) * 28.0)
		_solid_box(parent, Vector3(9.0, 6.0, 3.0), p, STONE_DARK, a)


static func _gate(parent: Node3D) -> void:
	for side in [-1.0, 1.0]:
		_solid_box(parent, Vector3(4.0, 12.0, 4.0), Vector3(5.0 * side, 6.0, 0.0), STONE)
		for i in 3:
			_box(parent, Vector3(1.0, 1.2, 1.0), Vector3(5.0 * side - 1.2 + i * 1.2, 12.6, -1.2), STONE_DARK)
	_solid_box(parent, Vector3(1.6, 6.0, 3.0), Vector3(-1.8, 3.0, 0.0), STONE_DARK)
	_solid_box(parent, Vector3(1.6, 6.0, 3.0), Vector3(1.8, 3.0, 0.0), STONE_DARK)
	_solid_box(parent, Vector3(7.2, 3.0, 3.0), Vector3(0.0, 7.5, 0.0), STONE)


static func _monument(parent: Node3D) -> void:
	_solid_box(parent, Vector3(6.0, 1.0, 6.0), Vector3(0.0, 0.5, 0.0), STONE_DARK)
	_cyl(parent, 1.0, 8.0, Vector3(0.0, 5.0, 0.0), STONE)
	_box(parent, Vector3(1.6, 2.6, 1.0), Vector3(0.0, 9.3, 0.0), BRONZE)
	var sphere := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.7
	sm.height = 1.4
	sphere.mesh = sm
	sphere.position = Vector3(0.0, 11.0, 0.0)
	sphere.material_override = _mat(BRONZE)
	parent.add_child(sphere)
	_collide(parent, Vector3(2.5, 11.0, 2.5), Vector3(0.0, 5.5, 0.0))


static func _ruins(parent: Node3D) -> void:
	var heights := [4.0, 2.5, 5.0, 3.0, 4.5]
	for i in heights.size():
		_solid_box(parent, Vector3(6.0, heights[i], 1.2), Vector3(-12.0 + i * 6.0, heights[i] * 0.5, 0.0), BRICK)
	_cyl(parent, 1.6, 14.0, Vector3(8.0, 7.0, 6.0), BRICK)
	_cyl(parent, 1.2, 10.0, Vector3(-14.0, 5.0, -5.0), BRICK)
	_collide(parent, Vector3(3.2, 14.0, 3.2), Vector3(8.0, 7.0, 6.0))
	_collide(parent, Vector3(2.4, 10.0, 2.4), Vector3(-14.0, 5.0, -5.0))


static func _label(parent: Node3D, text: String, height: float) -> void:
	if text.is_empty():
		return
	var label := Label3D.new()
	label.text = text
	label.position = Vector3(0.0, height, 0.0)
	label.font_size = 64
	label.pixel_size = 0.02
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(1.0, 1.0, 0.85)
	label.outline_size = 12
	label.outline_modulate = Color(0.0, 0.0, 0.0, 0.8)
	parent.add_child(label)


static func _box(parent: Node3D, size: Vector3, pos: Vector3, col: Color, yaw := 0.0) -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = pos
	mi.rotation.y = yaw
	mi.material_override = _mat(col)
	parent.add_child(mi)


static func _solid_box(parent: Node3D, size: Vector3, pos: Vector3, col: Color, yaw := 0.0) -> void:
	_box(parent, size, pos, col, yaw)
	_collide(parent, size, pos, yaw)


static func _cyl(parent: Node3D, radius: float, height: float, pos: Vector3, col: Color, top_radius := -1.0, rot_x := 0.0) -> void:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = radius if top_radius < 0.0 else top_radius
	mesh.height = height
	mesh.radial_segments = 16
	mi.mesh = mesh
	mi.position = pos
	mi.rotation.x = rot_x
	mi.material_override = _mat(col)
	parent.add_child(mi)


static func _prism(parent: Node3D, size: Vector3, pos: Vector3, col: Color) -> void:
	var mi := MeshInstance3D.new()
	var mesh := PrismMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = _mat(col)
	parent.add_child(mi)


static func _mat(col: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.9
	return mat


static func _collide(parent: Node3D, size: Vector3, pos: Vector3, yaw := 0.0) -> void:
	var body := StaticBody3D.new()
	parent.add_child(body)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	cs.position = pos
	cs.rotation.y = yaw
	body.add_child(cs)
