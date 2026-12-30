extends Node3D
## Teano Game: builds the environment, the city from OpenStreetMap data
## and spawns the player on the street nearest to the city center.

const CityBuilder := preload("res://scripts/city_builder.gd")
const TouchControls := preload("res://scripts/touch_controls.gd")

@onready var player: CharacterBody3D = $Player

var _pos_label: Label


func _ready() -> void:
	_setup_environment()
	_setup_ground()
	var data := _load_city_data()
	if data.is_empty():
		push_error("Impossibile caricare data/teano_data.json")
		return
	CityBuilder.build(self, data)
	_setup_ui()
	_spawn_player(data)
	var touch := TouchControls.new()
	touch.name = "TouchControls"
	touch.player = player
	add_child(touch)


func _process(_delta: float) -> void:
	if _pos_label != null:
		_pos_label.text = "X %.0f   Z %.0f" % [player.position.x, player.position.z]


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
	shape.size = Vector3(2000.0, 1.0, 2000.0)
	cs.shape = shape
	cs.position = Vector3(0.0, -0.5, 0.0)
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(2000.0, 1.0, 2000.0)
	mi.mesh = box
	mi.position = Vector3(0.0, -0.5, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.38, 0.45, 0.30)
	mi.material_override = mat
	body.add_child(mi)
	add_child(body)


func _setup_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var help := Label.new()
	help.text = "Teano Game\nWASD muoviti · Mouse guarda · Shift corri · Space salta · Esc libera il mouse"
	help.position = Vector2(12.0, 10.0)
	help.add_theme_color_override("font_color", Color.WHITE)
	help.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	help.add_theme_constant_override("outline_size", 4)
	layer.add_child(help)
	_pos_label = Label.new()
	_pos_label.position = Vector2(12.0, 78.0)
	_pos_label.add_theme_color_override("font_color", Color.WHITE)
	_pos_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	_pos_label.add_theme_constant_override("outline_size", 4)
	layer.add_child(_pos_label)


func _spawn_player(data: Dictionary) -> void:
	var best := Vector2.ZERO
	var best_dist := INF
	for road in data.get("roads", []):
		var t: String = road.get("t", "")
		if t == "footway" or t == "path" or t == "steps":
			continue
		var p: Array = road.get("p", [])
		for i in range(0, p.size(), 2):
			var v := Vector2(p[i], p[i + 1])
			var d := v.length_squared()
			if d < best_dist:
				best_dist = d
				best = v
	player.position = Vector3(best.x, 0.5, best.y)
