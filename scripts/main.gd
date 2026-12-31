extends Node3D
## Teano Game: guida in terza persona per la città di Teano generata da OpenStreetMap.

const CityBuilder := preload("res://scripts/city_builder.gd")
const TouchControls := preload("res://scripts/touch_controls.gd")
const Landmarks := preload("res://scripts/landmarks.gd")

## Centro storico: piazza del monumento Garibaldi-Vittorio Emanuele.
const SPAWN_CENTER := Vector2(800.0, 850.0)
const MAP_UI_SIZE := 220.0

@onready var car: CharacterBody3D = $Car

var _pos_label: Label
var _car_marker: ColorRect
var _map_center := Vector2.ZERO
var _map_range := 1.0


func _ready() -> void:
	_setup_environment()
	_setup_ground()
	var data := _load_city_data()
	if data.is_empty():
		push_error("Impossibile caricare data/teano_data.json")
		return
	CityBuilder.build(self, data)
	var landmarks_text := FileAccess.get_file_as_string("res://data/landmarks.json")
	var landmarks_data = JSON.parse_string(landmarks_text)
	if landmarks_data is Array:
		Landmarks.build(self, landmarks_data)
	_setup_ui()
	_spawn_car(data)
	var touch := TouchControls.new()
	touch.name = "TouchControls"
	touch.player = car
	touch.driving = true
	add_child(touch)


func _process(_delta: float) -> void:
	if _pos_label != null:
		_pos_label.text = "X %.0f   Z %.0f" % [car.position.x, car.position.z]
	_update_car_marker()


func _load_city_data() -> Dictionary:
	var text := FileAccess.get_file_as_string("res://data/teano_data.json")
	var parsed = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	return {}


func _setup_environment() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.25, 0.45, 0.75)
	sky_mat.sky_horizon_color = Color(0.75, 0.80, 0.85)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.75, 0.80, 0.85)
	env.fog_light_energy = 0.6
	env.fog_density = 0.004
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-50.0, -30.0, 0.0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	add_child(sun)


func _setup_ground() -> void:
	var body := StaticBody3D.new()
	body.name = "Ground"
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(20000.0, 1.0, 20000.0)
	cs.shape = shape
	cs.position = Vector3(0.0, -0.5, 0.0)
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(20000.0, 1.0, 20000.0)
	mi.mesh = box
	mi.position = Vector3(0.0, -0.5, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.38, 0.45, 0.30)
	mi.material_override = mat
	body.add_child(mi)
	add_child(body)


func _setup_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "UI"
	add_child(layer)
	_setup_minimap(layer)
	var help := Label.new()
	help.text = "Teano Game\nW/S accelera-frena · A/D sterza · Space freno a mano · Mouse guarda"
	help.position = Vector2(12.0, MAP_UI_SIZE + 26.0)
	help.add_theme_color_override("font_color", Color.WHITE)
	help.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	help.add_theme_constant_override("outline_size", 4)
	layer.add_child(help)
	_pos_label = Label.new()
	_pos_label.position = Vector2(12.0, MAP_UI_SIZE + 76.0)
	_pos_label.add_theme_color_override("font_color", Color.WHITE)
	_pos_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	_pos_label.add_theme_constant_override("outline_size", 4)
	layer.add_child(_pos_label)


func _setup_minimap(layer: CanvasLayer) -> void:
	var meta_text := FileAccess.get_file_as_string("res://data/minimap.json")
	var meta = JSON.parse_string(meta_text)
	if not (meta is Dictionary):
		return
	_map_center = Vector2(meta["center"][0], meta["center"][1])
	_map_range = float(meta["range"])
	var map_rect := TextureRect.new()
	map_rect.name = "Minimap"
	map_rect.texture = load("res://data/minimap.png")
	map_rect.position = Vector2(12.0, 12.0)
	map_rect.size = Vector2(MAP_UI_SIZE, MAP_UI_SIZE)
	map_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_rect.stretch_mode = TextureRect.STRETCH_SCALE
	layer.add_child(map_rect)
	_car_marker = ColorRect.new()
	_car_marker.name = "CarMarker"
	_car_marker.color = Color(1.0, 0.15, 0.15)
	_car_marker.size = Vector2(10.0, 10.0)
	map_rect.add_child(_car_marker)


func _update_car_marker() -> void:
	if _car_marker == null:
		return
	var rel := (Vector2(car.position.x, car.position.z) - _map_center) / (2.0 * _map_range) + Vector2(0.5, 0.5)
	rel = rel.clamp(Vector2.ZERO, Vector2.ONE)
	_car_marker.position = rel * MAP_UI_SIZE - _car_marker.size * 0.5


func _spawn_car(data: Dictionary) -> void:
	var best := SPAWN_CENTER
	var best_dir := Vector3.FORWARD
	var best_dist := INF
	for road in data.get("roads", []):
		var t: String = road.get("t", "")
		if t == "footway" or t == "path" or t == "steps":
			continue
		var p: Array = road.get("p", [])
		for i in range(0, p.size() - 2, 2):
			var v := Vector2(p[i], p[i + 1])
			var d := (v - SPAWN_CENTER).length_squared()
			if d < best_dist:
				best_dist = d
				best = v
				var dir := Vector3(p[i + 2] - p[i], 0.0, p[i + 3] - p[i + 1])
				if dir.length_squared() > 0.0001:
					best_dir = dir.normalized()
	car.position = Vector3(best.x, 0.5, best.y)
	car.rotation.y = atan2(-best_dir.x, -best_dir.z)
