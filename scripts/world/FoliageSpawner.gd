class_name FoliageSpawner
extends Node3D

var tree_multimesh: MultiMeshInstance3D
var bamboo_multimesh: MultiMeshInstance3D

# Tạo tán cây nhiệt đới đa tầng bằng SurfaceTool (không dùng khối cầu đơn giản)
func _create_tropical_tree_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Thân cây thuôn dần (7 cạnh)
	var segs := 7
	var trunk_h := 3.2
	var r_bot := 0.34
	var r_top := 0.16
	for i in range(segs):
		var a0 := TAU * float(i) / float(segs)
		var a1 := TAU * float(i + 1) / float(segs)
		var b0 := Vector3(cos(a0) * r_bot, 0.0, sin(a0) * r_bot)
		var b1 := Vector3(cos(a1) * r_bot, 0.0, sin(a1) * r_bot)
		var t0 := Vector3(cos(a0) * r_top, trunk_h, sin(a0) * r_top)
		var t1 := Vector3(cos(a1) * r_top, trunk_h, sin(a1) * r_top)
		st.set_color(Color(0.28, 0.20, 0.13))
		st.add_vertex(b0); st.add_vertex(b1); st.add_vertex(t0)
		st.add_vertex(b1); st.add_vertex(t1); st.add_vertex(t0)

	# 3 tầng tán lá xếp lớp không đều tự nhiên
	var layers := [
		{"y": 2.6, "h": 2.2, "r": 2.3, "col": Color(0.11, 0.27, 0.09)},
		{"y": 3.8, "h": 2.0, "r": 1.85, "col": Color(0.15, 0.33, 0.11)},
		{"y": 4.9, "h": 1.5, "r": 1.15, "col": Color(0.20, 0.39, 0.13)},
	]
	for layer in layers:
		var apex := Vector3(0.0, layer.y + layer.h, 0.0)
		var sides := 7
		for i in range(sides):
			var a0 := TAU * float(i) / float(sides) + layer.y * 0.4
			var a1 := TAU * float(i + 1) / float(sides) + layer.y * 0.4
			var r0 := layer.r * (0.85 + 0.25 * sin(a0 * 3.0))
			var r1 := layer.r * (0.85 + 0.25 * sin(a1 * 3.0))
			var p0 := Vector3(cos(a0) * r0, layer.y, sin(a0) * r0)
			var p1 := Vector3(cos(a1) * r1, layer.y, sin(a1) * r1)
			st.set_color(layer.col)
			st.add_vertex(p0); st.add_vertex(p1); st.add_vertex(apex)

	st.generate_normals()
	return st.commit()

# Tạo bụi tre Việt Nam gồm nhiều thân tre mảnh vươn cong
func _create_bamboo_cluster_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var stalks := [
		Vector2(0.0, 0.0), Vector2(0.45, 0.3), Vector2(-0.4, 0.35),
		Vector2(0.25, -0.45), Vector2(-0.35, -0.3)
	]
	for idx in range(stalks.size()):
		var base := stalks[idx]
		var h := 5.5 + float(idx % 3) * 1.1
		var lean := Vector2(base.x * 1.8, base.y * 1.8)
		var r := 0.075
		for i in range(5):
			var a0 := TAU * float(i) / 5.0
			var a1 := TAU * float(i + 1) / 5.0
			var b0 := Vector3(base.x + cos(a0) * r, 0.0, base.y + sin(a0) * r)
			var b1 := Vector3(base.x + cos(a1) * r, 0.0, base.y + sin(a1) * r)
			var t0 := Vector3(base.x + lean.x + cos(a0) * r * 0.5, h, base.y + lean.y + sin(a0) * r * 0.5)
			var t1 := Vector3(base.x + lean.x + cos(a1) * r * 0.5, h, base.y + lean.y + sin(a1) * r * 0.5)
			st.set_color(Color(0.26, 0.42, 0.16))
			st.add_vertex(b0); st.add_vertex(b1); st.add_vertex(t0)
			st.add_vertex(b1); st.add_vertex(t1); st.add_vertex(t0)

		# Chùm lá ngọn tre
		var tip := Vector3(base.x + lean.x, h + 0.6, base.y + lean.y)
		for j in range(5):
			var a0 := TAU * float(j) / 5.0
			var a1 := TAU * float(j + 1) / 5.0
			var p0 := Vector3(tip.x + cos(a0) * 1.1, h - 0.7, tip.z + sin(a0) * 1.1)
			var p1 := Vector3(tip.x + cos(a1) * 1.1, h - 0.7, tip.z + sin(a1) * 1.1)
			st.set_color(Color(0.18, 0.38, 0.12))
			st.add_vertex(p0); st.add_vertex(p1); st.add_vertex(tip)

	st.generate_normals()
	return st.commit()

func spawn_foliage(terrain: TerrainBuilder, village_centers: Array[Vector2]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 909100

	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.85

	var tree_transforms: Array[Transform3D] = []
	var bamboo_transforms: Array[Transform3D] = []

	var half := GameConfig.MAP_HALF - 18.0

	# Rải 1.400 cây rừng trên đồi và ven núi
	for i in range(1400):
		var x := rng.randf_range(-half, half)
		var z := rng.randf_range(-half, half)
		if _is_near_village(x, z, village_centers, 22.0):
			continue
		var y := terrain.get_height(x, z)
		if y < GameConfig.WATER_LEVEL + 2.8 or y > 32.0:
			continue
		var scale_f := rng.randf_range(0.85, 1.55)
		var basis := Basis.from_euler(Vector3(0.0, rng.randf_range(0.0, TAU), 0.0)).scaled(Vector3.ONE * scale_f)
		tree_transforms.append(Transform3D(basis, Vector3(x, y - 0.25, z)))

	# Rải 450 bụi tre ven sông và quanh làng
	for i in range(450):
		var z := rng.randf_range(-half, half)
		var river_x := terrain.get_river_center_x(z)
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var x := river_x + side * rng.randf_range(24.0, 58.0)
		if absf(x) > half:
			continue
		var y := terrain.get_height(x, z)
		if y < GameConfig.WATER_LEVEL + 1.0 or y > 10.0:
			continue
		var scale_f := rng.randf_range(0.8, 1.3)
		var basis := Basis.from_euler(Vector3(0.0, rng.randf_range(0.0, TAU), 0.0)).scaled(Vector3.ONE * scale_f)
		bamboo_transforms.append(Transform3D(basis, Vector3(x, y - 0.15, z)))

	tree_multimesh = _create_multimesh("TropicalForest", _create_tropical_tree_mesh(), mat, tree_transforms)
	bamboo_multimesh = _create_multimesh("BambooGroves", _create_bamboo_cluster_mesh(), mat, bamboo_transforms)
	add_child(tree_multimesh)
	add_child(bamboo_multimesh)

	GraphicsManager.quality_changed.connect(_on_quality_changed)
	_on_quality_changed(GraphicsManager.current_quality)

func _create_multimesh(node_name: String, mesh: Mesh, mat: Material, transforms: Array[Transform3D]) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])

	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.material_override = mat
	return mmi

func _is_near_village(x: float, z: float, centers: Array[Vector2], radius: float) -> bool:
	var p := Vector2(x, z)
	for c in centers:
		if p.distance_to(c) < radius:
			return true
	return false

func _on_quality_changed(level: GraphicsManager.QualityLevel) -> void:
	var cast := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if level == GraphicsManager.QualityLevel.LOW:
		cast = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if tree_multimesh:
		tree_multimesh.cast_shadow = cast
	if bamboo_multimesh:
		bamboo_multimesh.cast_shadow = cast
