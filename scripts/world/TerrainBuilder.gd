class_name TerrainBuilder
extends Node

var noise_continent := FastNoiseLite.new()
var noise_hills := FastNoiseLite.new()
var noise_detail := FastNoiseLite.new()

func _init() -> void:
	noise_continent.seed = 202701
	noise_continent.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise_continent.frequency = 0.0038
	noise_continent.fractal_octaves = 4

	noise_hills.seed = 202702
	noise_hills.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise_hills.frequency = 0.011
	noise_hills.fractal_octaves = 3

	noise_detail.seed = 202703
	noise_detail.frequency = 0.035

# Hàm tính đường sông uốn lượn xuyên qua bản đồ
func get_river_center_x(z: float) -> float:
	return sin(z * 0.014) * 58.0 + cos(z * 0.0065) * 32.0

func get_height(x: float, z: float) -> float:
	var half := GameConfig.MAP_HALF
	# 1. Tạo vùng đồng bằng ở trung tâm và đồi núi cao dần về phía Bắc/Tây
	var n_base := noise_continent.get_noise_2d(x, z)
	var n_hill := noise_hills.get_noise_2d(x, z)
	var n_det := noise_detail.get_noise_2d(x, z)

	var mountain_bias := clampf((-z / half) * 0.55 + (-x / half) * 0.35 + 0.2, 0.0, 1.0)
	var h := 2.2 + n_base * 6.5 + maxf(0.0, n_hill) * 28.0 * mountain_bias + n_det * 1.1

	# 2. Tạo dãy núi bao quanh rìa bản đồ để che mép tự nhiên
	var edge_dist := maxf(absf(x), absf(z)) / half
	if edge_dist > 0.72:
		var t := smoothstep(0.72, 1.0, edge_dist)
		h += t * 34.0 + absf(n_hill) * t * 14.0

	# 3. Khoét lòng sông uốn lượn
	var river_x := get_river_center_x(z)
	var dist_river := absf(x - river_x)
	var river_width := 22.0 + sin(z * 0.025) * 5.0
	if dist_river < river_width * 2.2:
		var rt := 1.0 - smoothstep(river_width * 0.45, river_width * 2.2, dist_river)
		h = lerpf(h, GameConfig.WATER_LEVEL - 3.6, rt)

	return h

func build_terrain_mesh() -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var size := GameConfig.MAP_SIZE
	var half := GameConfig.MAP_HALF
	var res := GameConfig.MAP_RESOLUTION
	var step := size / float(res)

	var heights := PackedFloat32Array()
	heights.resize((res + 1) * (res + 1))

	for iz in range(res + 1):
		var z := -half + iz * step
		for ix in range(res + 1):
			var x := -half + ix * step
			heights[iz * (res + 1) + ix] = get_height(x, z)

	for iz in range(res):
		for ix in range(res):
			var i00 := iz * (res + 1) + ix
			var i10 := i00 + 1
			var i01 := i00 + (res + 1)
			var i11 := i01 + 1

			var x0 := -half + ix * step
			var x1 := x0 + step
			var z0 := -half + iz * step
			var z1 := z0 + step

			var v00 := Vector3(x0, heights[i00], z0)
			var v10 := Vector3(x1, heights[i10], z0)
			var v01 := Vector3(x0, heights[i01], z1)
			var v11 := Vector3(x1, heights[i11], z1)

			st.add_vertex(v00)
			st.add_vertex(v10)
			st.add_vertex(v01)

			st.add_vertex(v10)
			st.add_vertex(v11)
			st.add_vertex(v01)

	st.generate_normals()
	st.generate_tangents()

	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = "VietnamTerrain"
	mesh_inst.mesh = st.commit()
	mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/vietnam_terrain.gdshader")
	mat.set_shader_parameter("water_level", GameConfig.WATER_LEVEL)
	mesh_inst.material_override = mat

	return mesh_inst

func build_river_mesh() -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = Vector2(GameConfig.MAP_SIZE, GameConfig.MAP_SIZE)
	plane.subdivide_width = 96
	plane.subdivide_depth = 96

	var water := MeshInstance3D.new()
	water.name = "VietnamRiver"
	water.mesh = plane
	water.position.y = GameConfig.WATER_LEVEL
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/vietnam_river.gdshader")
	water.material_override = mat
	return water
