extends RefCounted
## Builds the city of Teano from OpenStreetMap data.
## Input coordinates are local metric meters on the XZ plane (see data/teano_data.json).
## Roads have UVs for lane markings, sidewalks and roadside trees; buildings have
## facade UVs used by shaders/building.gdshader for windows and roofs.

const ROAD_Y := 0.02
const SIDEWALK_Y := 0.16
const SIDEWALK_W := 1.6
const MAX_TREES := 1400


static func build(parent: Node3D, data: Dictionary) -> void:
	var roads: Array = data.get("roads", [])
	var buildings: Array = data.get("buildings", [])
	_build_roads(parent, roads)
	_build_buildings(parent, buildings)
	_build_trees(parent, roads)


static func _build_roads(parent: Node3D, roads: Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/road.gdshader")
	st.set_material(mat)
	for road in roads:
		_add_road(st, road)
	var mesh := st.commit()
	if mesh == null:
		return
	var mi := MeshInstance3D.new()
	mi.name = "Roads"
	mi.mesh = mesh
	parent.add_child(mi)


static func _add_road(st: SurfaceTool, road: Dictionary) -> void:
	var p: Array = road.get("p", [])
	if p.size() < 4:
		return
	@warning_ignore("integer_division")
	var n: int = p.size() / 2
	var t: String = road.get("t", "")
	var w := _road_width(t)
	var col := _road_color(t)
	col.a = 1.0 if w >= 6.0 else 0.0
	var pts: Array[Vector3] = []
	var dists: Array[float] = [0.0]
	for i in n:
		pts.append(Vector3(p[i * 2], ROAD_Y, p[i * 2 + 1]))
		if i > 0:
			dists.append(dists[i - 1] + pts[i].distance_to(pts[i - 1]))
	var lefts: Array[Vector3] = []
	var rights: Array[Vector3] = []
	var left_dirs: Array[Vector3] = []
	for i in n:
		var dir := Vector3.ZERO
		if i > 0:
			dir += (pts[i] - pts[i - 1]).normalized()
		if i < n - 1:
			dir += (pts[i + 1] - pts[i]).normalized()
		if dir.length_squared() < 0.0001:
			dir = Vector3.FORWARD
		dir = dir.normalized()
		var left := Vector3.UP.cross(dir).normalized()
		left_dirs.append(left)
		lefts.append(pts[i] + left * (w * 0.5))
		rights.append(pts[i] - left * (w * 0.5))
	for i in n - 1:
		var u0 := dists[i]
		var u1 := dists[i + 1]
		_quad(st, lefts[i], lefts[i + 1], rights[i], rights[i + 1], col,
			Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u0, 1.0), Vector2(u1, 1.0))
		if w >= 6.0:
			_add_sidewalks(st, lefts, rights, left_dirs, dists, i)


static func _add_sidewalks(st: SurfaceTool, lefts: Array[Vector3], rights: Array[Vector3], left_dirs: Array[Vector3], dists: Array[float], i: int) -> void:
	var concrete := Color(0.56, 0.55, 0.51, 0.0)
	var curb := Color(0.45, 0.44, 0.41, 0.0)
	var u0 := dists[i]
	var u1 := dists[i + 1]
	for side in [1.0, -1.0]:
		var inner0: Vector3 = lefts[i] if side > 0.0 else rights[i]
		var inner1: Vector3 = lefts[i + 1] if side > 0.0 else rights[i + 1]
		var out_dir: Vector3 = left_dirs[i] * side
		var out_dir1: Vector3 = left_dirs[i + 1] * side
		var outer0 := inner0 + out_dir * SIDEWALK_W
		var outer1 := inner1 + out_dir1 * SIDEWALK_W
		var in0 := Vector3(inner0.x, SIDEWALK_Y, inner0.z)
		var in1 := Vector3(inner1.x, SIDEWALK_Y, inner1.z)
		var out0 := Vector3(outer0.x, SIDEWALK_Y, outer0.z)
		var out1 := Vector3(outer1.x, SIDEWALK_Y, outer1.z)
		_quad(st, in0, in1, out0, out1, concrete,
			Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u0, 1.0), Vector2(u1, 1.0))
		var curb_normal := -out_dir
		var in0_low := Vector3(inner0.x, ROAD_Y, inner0.z)
		var in1_low := Vector3(inner1.x, ROAD_Y, inner1.z)
		_quad(st, in0_low, in1_low, in0, in1, curb,
			Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u0, 1.0), Vector2(u1, 1.0), curb_normal)


static func _build_buildings(parent: Node3D, buildings: Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/building.gdshader")
	st.set_material(mat)
	var body := StaticBody3D.new()
	body.name = "Buildings"
	parent.add_child(body)
	var idx := 0
	for b in buildings:
		_add_building(st, body, b, idx)
		idx += 1
	var mesh := st.commit()
	if mesh == null:
		return
	var mi := MeshInstance3D.new()
	mi.name = "BuildingMeshes"
	mi.mesh = mesh
	parent.add_child(mi)


static func _add_building(st: SurfaceTool, body: StaticBody3D, b: Dictionary, idx: int) -> void:
	var p: Array = b.get("p", [])
	if p.size() < 6:
		return
	@warning_ignore("integer_division")
	var n: int = p.size() / 2
	var h: float = b.get("h", 7.5)
	var poly := PackedVector2Array()
	var pts: Array[Vector3] = []
	for i in n:
		var v2 := Vector2(p[i * 2], p[i * 2 + 1])
		poly.append(v2)
		pts.append(Vector3(v2.x, 0.0, v2.y))
	var col := _building_color(idx)
	var ccw := _signed_area(poly) > 0.0
	var u := 0.0
	for i in n:
		var a := pts[i]
		var b2 := pts[(i + 1) % n]
		var d := b2 - a
		var edge_len := d.length()
		if edge_len < 0.0001:
			continue
		d = d / edge_len
		var normal := Vector3(d.z, 0.0, -d.x)
		if not ccw:
			normal = -normal
		var a_top := Vector3(a.x, h, a.z)
		var b_top := Vector3(b2.x, h, b2.z)
		_tri_uv(st, a, b2, b_top, col, normal,
			Vector2(u, 0.0), Vector2(u + edge_len, 0.0), Vector2(u + edge_len, h))
		_tri_uv(st, a, b_top, a_top, col, normal,
			Vector2(u, 0.0), Vector2(u + edge_len, h), Vector2(u, h))
		u += edge_len
	var indices := Geometry2D.triangulate_polygon(poly)
	var roof_col := col.lightened(0.08)
	var t := 0
	while t + 2 < indices.size():
		var v0 := Vector3(poly[indices[t]].x, h, poly[indices[t]].y)
		var v1 := Vector3(poly[indices[t + 1]].x, h, poly[indices[t + 1]].y)
		var v2 := Vector3(poly[indices[t + 2]].x, h, poly[indices[t + 2]].y)
		_tri_uv(st, v0, v1, v2, roof_col, Vector3.UP,
			Vector2(v0.x, v0.z) * 0.2, Vector2(v1.x, v1.z) * 0.2, Vector2(v2.x, v2.z) * 0.2)
		t += 3
	var shape := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	for v in pts:
		points.append(v)
		points.append(Vector3(v.x, h, v.z))
	shape.points = points
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)


static func _build_trees(parent: Node3D, roads: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var order: Array[int] = []
	for i in roads.size():
		order.append(i)
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := order[i]
		order[i] = order[j]
		order[j] = tmp
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	for idx in order:
		if transforms.size() >= MAX_TREES:
			break
		var road: Dictionary = roads[idx]
		var t: String = road.get("t", "")
		if t == "footway" or t == "path" or t == "steps" or t == "service" or t == "pedestrian":
			continue
		var p: Array = road.get("p", [])
		if p.size() < 4:
			continue
		var pts: Array[Vector3] = []
		var dists: Array[float] = [0.0]
		for k in range(0, p.size(), 2):
			pts.append(Vector3(p[k], 0.0, p[k + 1]))
			if k > 0:
				dists.append(dists[dists.size() - 1] + pts[pts.size() - 1].distance_to(pts[pts.size() - 2]))
		var length := dists[dists.size() - 1]
		if length < 20.0:
			continue
		var count := mini(int(length / 30.0), 6)
		var w := _road_width(t)
		for n in count:
			if transforms.size() >= MAX_TREES:
				break
			var d := rng.randf() * length
			var seg := 1
			while seg < dists.size() - 1 and dists[seg] < d:
				seg += 1
			var seg_len := dists[seg] - dists[seg - 1]
			var f := 0.0 if seg_len < 0.001 else (d - dists[seg - 1]) / seg_len
			var pos := pts[seg - 1].lerp(pts[seg], f)
			var dir := (pts[seg] - pts[seg - 1]).normalized()
			var left := Vector3.UP.cross(dir).normalized()
			var side := 1.0 if rng.randf() > 0.5 else -1.0
			pos += left * side * (w * 0.5 + SIDEWALK_W + rng.randf_range(0.5, 2.5))
			var yaw := rng.randf() * TAU
			var scale := rng.randf_range(0.8, 1.3)
			transforms.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale), pos))
			colors.append(Color(0.15, 0.35, 0.12).lerp(Color(0.35, 0.5, 0.18), rng.randf()))
	if transforms.is_empty():
		return
	var trunk_mm := MultiMesh.new()
	trunk_mm.transform_format = MultiMesh.TRANSFORM_3D
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.12
	trunk_mesh.bottom_radius = 0.2
	trunk_mesh.height = 2.6
	trunk_mesh.radial_segments = 6
	trunk_mm.mesh = trunk_mesh
	trunk_mm.instance_count = transforms.size()
	var foliage_mm := MultiMesh.new()
	foliage_mm.transform_format = MultiMesh.TRANSFORM_3D
	foliage_mm.use_colors = true
	var foliage_mesh := SphereMesh.new()
	foliage_mesh.radius = 1.5
	foliage_mesh.height = 3.0
	foliage_mesh.radial_segments = 8
	foliage_mesh.rings = 4
	foliage_mm.mesh = foliage_mesh
	foliage_mm.instance_count = transforms.size()
	for i in transforms.size():
		trunk_mm.set_instance_transform(i, transforms[i])
		foliage_mm.set_instance_transform(i, transforms[i] * Transform3D(Basis.IDENTITY, Vector3(0.0, 3.4, 0.0)))
		foliage_mm.set_instance_color(i, colors[i])
	var trunk_mi := MultiMeshInstance3D.new()
	trunk_mi.name = "TreeTrunks"
	trunk_mi.multimesh = trunk_mm
	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.35, 0.25, 0.16)
	trunk_mat.roughness = 0.9
	trunk_mi.material_override = trunk_mat
	parent.add_child(trunk_mi)
	var foliage_mi := MultiMeshInstance3D.new()
	foliage_mi.name = "TreeFoliage"
	foliage_mi.multimesh = foliage_mm
	var foliage_mat := StandardMaterial3D.new()
	foliage_mat.vertex_color_use_as_albedo = true
	foliage_mat.roughness = 0.9
	foliage_mi.material_override = foliage_mat
	parent.add_child(foliage_mi)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, uv_a: Vector2, uv_b: Vector2, uv_c: Vector2, uv_d: Vector2, normal := Vector3.UP) -> void:
	_tri_uv(st, a, b, c, col, normal, uv_a, uv_b, uv_c)
	_tri_uv(st, c, b, d, col, normal, uv_c, uv_b, uv_d)


static func _tri_uv(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color, normal: Vector3, uv_a: Vector2, uv_b: Vector2, uv_c: Vector2) -> void:
	var verts := [a, b, c]
	var uvs := [uv_a, uv_b, uv_c]
	for k in 3:
		st.set_normal(normal)
		st.set_color(col)
		st.set_uv(uvs[k])
		st.add_vertex(verts[k])


static func _road_width(t: String) -> float:
	match t:
		"motorway", "trunk", "primary":
			return 12.0
		"secondary", "tertiary":
			return 8.0
		"residential", "unclassified", "living_street":
			return 6.0
		"service":
			return 4.0
		_:
			return 2.5


static func _road_color(t: String) -> Color:
	match t:
		"motorway", "trunk", "primary":
			return Color(0.16, 0.16, 0.18)
		"secondary", "tertiary":
			return Color(0.22, 0.22, 0.24)
		"residential", "unclassified", "living_street":
			return Color(0.28, 0.28, 0.30)
		"service":
			return Color(0.32, 0.31, 0.30)
		_:
			return Color(0.48, 0.42, 0.36)


static func _building_color(idx: int) -> Color:
	var rng := RandomNumberGenerator.new()
	rng.seed = idx * 7919 + 17
	var base := Color(0.78, 0.70, 0.58)
	base = base.lerp(Color(0.62, 0.52, 0.42), rng.randf())
	base = base.lerp(Color(0.85, 0.80, 0.72), rng.randf() * 0.5)
	return base


static func _signed_area(poly: PackedVector2Array) -> float:
	var area := 0.0
	for i in poly.size():
		var j := (i + 1) % poly.size()
		area += poly[i].x * poly[j].y - poly[j].x * poly[i].y
	return area * 0.5
