class_name PrototypeAssetSpawner
extends Node3D

# Nạp mô hình 3D thực tế (.glb) từ res://assets/models/
# KHÔNG thay thế bằng hình khối đơn giản để giả lập đồ họa hoàn chỉnh.
# Nếu thiếu file .glb, hệ thống sẽ báo rõ trong danh sách missing_models.

const MODEL_PATHS := {
	"vietnam_house": "res://assets/models/buildings/vietnam_house.glb",
	"concrete_bridge": "res://assets/models/structures/concrete_bridge.glb",
	"tree_tropical_a": "res://assets/models/foliage/tree_tropical_a.glb",
	"tree_tropical_b": "res://assets/models/foliage/tree_tropical_b.glb",
	"bush_cluster": "res://assets/models/foliage/bush_cluster.glb",
	"rock_boulder": "res://assets/models/props/rock_boulder.glb",
	"wooden_fence": "res://assets/models/props/wooden_fence.glb",
	"utility_pole": "res://assets/models/props/utility_pole.glb"
}

var loaded_models: Dictionary = {}
var missing_models: Array[String] = []

func spawn_all(map_builder: PrototypeMapBuilder, pbr_lib: PBRMaterialLibrary) -> void:
	_scan_models()
	_spawn_bridge(map_builder, pbr_lib)
	_spawn_village(map_builder)
	_spawn_forest_and_details(map_builder)
	_spawn_utility_poles(map_builder)

func _scan_models() -> void:
	loaded_models.clear()
	missing_models.clear()
	for key in MODEL_PATHS.keys():
		var path: String = MODEL_PATHS[key]
		if ResourceLoader.exists(path):
			loaded_models[key] = load(path)
		else:
			missing_models.append(key)

func _spawn_bridge(map_builder: PrototypeMapBuilder, pbr_lib: PBRMaterialLibrary) -> void:
	var bz := 10.0
	var bx := map_builder.get_river_x(bz)
	var by := 2.9

	if loaded_models.has("concrete_bridge"):
		var inst: Node3D = loaded_models["concrete_bridge"].instantiate()
		inst.name = "ConcreteBridge"
		inst.position = Vector3(bx, by, bz)
		add_child(inst)
	else:
		# Khung định vị vị trí cầu (chờ nạp model concrete_bridge.glb)
		var marker := _create_layout_marker("Missing_Bridge_GLB", Vector3(bx, by, bz), Vector3(62.0, 1.2, 10.0), pbr_lib.get_mat("concrete"))
		add_child(marker)

func _spawn_village(map_builder: PrototypeMapBuilder) -> void:
	# 12 vị trí nhà quê Bắc Bộ có sân, kết nối tự nhiên dọc theo đường đất làng
	var house_plots := [
		Vector3(122, 0, 42), Vector3(118, 0, 68), Vector3(124, 0, 96), Vector3(116, 0, 124),
		Vector3(168, 0, 38), Vector3(174, 0, 64), Vector3(166, 0, 92), Vector3(176, 0, 120),
		Vector3(198, 0, 52), Vector3(204, 0, 84), Vector3(196, 0, 112), Vector3(148, 0, 142)
	]
	var village_root := Node3D.new()
	village_root.name = "Village_BacBo"
	add_child(village_root)

	var rng := RandomNumberGenerator.new()
	rng.seed = 202711

	for i in range(house_plots.size()):
		var p := house_plots[i]
		p.y = map_builder.get_height(p.x, p.z)
		if loaded_models.has("vietnam_house"):
			var house: Node3D = loaded_models["vietnam_house"].instantiate()
			house.position = p
			house.rotation.y = (PI * 0.5 if p.x < 145.0 else -PI * 0.5) + rng.randf_range(-0.12, 0.12)
			house.scale = Vector3.ONE * rng.randf_range(0.92, 1.08)
			village_root.add_child(house)
		else:
			var m := _create_layout_marker("Missing_House_%d" % (i + 1), p + Vector3(0, 1.5, 0), Vector3(8.0, 3.0, 6.0), null)
			village_root.add_child(m)

func _spawn_forest_and_details(map_builder: PrototypeMapBuilder) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 884422

	# Rải cây bằng Node/LOD nếu đã có file .glb thật
	if loaded_models.has("tree_tropical_a") or loaded_models.has("tree_tropical_b"):
		var forest := Node3D.new()
		forest.name = "NaturalForest"
		add_child(forest)
		var keys: Array[String] = []
		if loaded_models.has("tree_tropical_a"): keys.append("tree_tropical_a")
		if loaded_models.has("tree_tropical_b"): keys.append("tree_tropical_b")

		for i in range(260):
			var x := rng.randf_range(-420.0, 420.0)
			var z := rng.randf_range(-420.0, 420.0)
			var h := map_builder.get_height(x, z)
			if h < PrototypeMapBuilder.WATER_LEVEL + 2.5 or map_builder.is_in_village_zone(x, z):
				continue
			if absf(z - map_builder.get_asphalt_road_z(x)) < 11.0:
				continue
			var key: String = keys[i % keys.size()]
			var tree: Node3D = loaded_models[key].instantiate()
			tree.position = Vector3(x, h - 0.15, z)
			tree.rotation.y = rng.randf_range(0.0, TAU)
			tree.scale = Vector3.ONE * rng.randf_range(0.85, 1.45)
			forest.add_child(tree)

func _spawn_utility_poles(map_builder: PrototypeMapBuilder) -> void:
	if not loaded_models.has("utility_pole"):
		return
	var poles_root := Node3D.new()
	poles_root.name = "UtilityPoles"
	add_child(poles_root)
	for x in range(-360, 361, 45):
		var z := map_builder.get_asphalt_road_z(float(x)) + 7.5
		if absf(float(x) - map_builder.get_river_x(z)) < 36.0:
			continue
		var y := map_builder.get_height(float(x), z)
		var pole: Node3D = loaded_models["utility_pole"].instantiate()
		pole.position = Vector3(float(x), y, z)
		poles_root.add_child(pole)

func _create_layout_marker(marker_name: String, pos: Vector3, box_size: Vector3, custom_mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = marker_name
	var box := BoxMesh.new()
	box.size = box_size
	mi.mesh = box
	mi.position = pos
	if custom_mat:
		mi.material_override = custom_mat
	else:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.55, 0.35, 0.25, 0.65)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mi.material_override = mat
	return mi
