extends RefCounted
## Builds the city of Teano from OpenStreetMap data.
## Input coordinates are local metric meters on the XZ plane (see data/teano_data.json).

const ROAD_Y := 0.02


static func build(parent: Node3D, data: Dictionary) -> void:
	_build_roads(parent, data.get("roads", []))
	_build_buildings(parent, data.get("buildings", []))


static func _build_roads(parent: Node3D, roads: Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.95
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
	var w := _road_width(road.get("t", ""))
	var col := _road_color(road.get("t", ""))
	var pts: Array[Vector3] = []
	for i in n:
		pts.append(Vector3(p[i * 2], ROAD_Y, p[i * 2 + 1]))
	var lefts: Array[Vector3] = []
	var rights: Array[Vector3] = []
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
		lefts.append(pts[i] + left * (w * 0.5))
		rights.append(pts[i] - left * (w * 0.5))
	for i in n - 1:
		_tri(st, lefts[i], lefts[i + 1], rights[i], col)
		_tri(st, rights[i], lefts[i + 1], rights[i + 1], col)


static func _build_buildings(parent: Node3D, buildings: Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.9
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
	for i in n:
		var a := pts[i]
		var b2 := pts[(i + 1) % n]
		var d := b2 - a
		if d.length_squared() < 0.0001:
			continue
		d = d.normalized()
		var normal := Vector3(d.z, 0.0, -d.x)
		if not ccw:
			normal = -normal
		var a_top := Vector3(a.x, h, a.z)
		var b_top := Vector3(b2.x, h, b2.z)
		_tri(st, a, b2, b_top, col, normal)
		_tri(st, a, b_top, a_top, col, normal)
	var indices := Geometry2D.triangulate_polygon(poly)
	var roof_col := col.lightened(0.08)
	var t := 0
	while t + 2 < indices.size():
		var v0 := Vector3(poly[indices[t]].x, h, poly[indices[t]].y)
		var v1 := Vector3(poly[indices[t + 1]].x, h, poly[indices[t + 1]].y)
		var v2 := Vector3(poly[indices[t + 2]].x, h, poly[indices[t + 2]].y)
		_tri(st, v0, v1, v2, roof_col)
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


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color, normal := Vector3.UP) -> void:
	for v in [a, b, c]:
		st.set_normal(normal)
		st.set_color(col)
		st.add_vertex(v)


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
