class_name PrototypeMapBuilder
extends Node3D

# Bản đồ mẫu 1 km² (1000m x 1000m) phong cách Đồng bằng Bắc Bộ
const MAP_SIZE: float = 1000.0
const MAP_HALF: float = 500.0
const GRID_RES: int = 220
const WATER_LEVEL: float = -1.8

var noise_base := FastNoiseLite.new()
var noise_hill := FastNoiseLite.new()
var noise_micro := FastNoiseLite.new()

func _init() -> void:
	noise_base.seed = 1101
	noise_base.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise_base.frequency = 0.0022
	noise_base.fractal_octaves = 4

	noise_hill.seed = 1102
	noise_hill.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise_hill.frequency = 0.0065
	noise_hill.fractal_octaves = 3

	noise_micro.seed = 1103
	noise_micro.frequency = 0.025

# Con sông uốn lượn chạy dọc bản đồ
func get_river_x(z: float) -> float:
	return sin(z * 0.0075) * 95.0 + cos(z * 0.0032) * 45.0 - 40.0

# Đường nhựa chính cắt ngang sông (có cầu tại z = 10)
func get_asphalt_road_z(x: float) -> float:
	return 10.0 + sin(x * 0.006) * 28.0

# Đường đất rẽ vào làng quê Bắc Bộ (phía Đông sông)
func get_village_road_x(z: float) -> float:
	return 145.0 + sin(z * 0.015) * 18.0

func get_height(x: float, z: float) -> float:
	var n1 := noise_base.get_noise_2d(x, z)
	var n2 := noise_hill.get_noise_2d(x, z)
	var n3 := noise_micro.get_noise_2d(x, z)

	# Đồng bằng nhấp nhô tự nhiên (không phẳng tuyệt đối)
	var h := 2.4 + n1 * 3.2 + n3 * 0.45

	# Đồi núi thấp phía Bắc và Tây Bắc
	var hill_zone := clampf((-z - 120.0) / 260.0 + (-x - 100.0) / 380.0, 0.0, 1.0)
	h += maxf(0.0, n2 + 0.35) * 32.0 * hill_zone * hill_zone

	# Dãy đồi bao quanh mép xa để che đường chân trời tự nhiên
	var edge := maxf(absf(x), absf(z)) / MAP_HALF
	if edge > 0.78:
		var et := smoothstep(0.78, 1.0, edge)
		h += et * 42.0 + absf(n2) * et * 15.0

	# Khoét lòng sông
	var rx := get_river_x(z)
	var dist_river := absf(x - rx)
	var r_width := 28.0 + sin(z * 0.018) * 6.0
	if dist_river < r_width * 2.4:
		var rt := 1.0 - smoothstep(r_width * 0.45, r_width * 2.4, dist_river)
		h = lerpf(h, WATER_LEVEL - 4.2, rt)

	# Làm êm nền đường nhựa (trừ đoạn đi qua cầu trên sông)
	var rz := get_asphalt_road_z(x)
	var dist_road := absf(z - rz)
	if dist_road < 12.0 and dist_river > r_width * 1.1:
		var road_t := 1.0 - smoothstep(4.5, 12.0, dist_road)
		h = lerpf(h, maxf(h, 2.8), road_t * 0.75)

	return h

# Tính kênh pha trộn vật liệu (R: Nhựa, G: Đất, B: Ruộng lúa, A: Bờ ruộng)
func _get_splat_color(x: float, z: float, h: float) -> Color:
	var r_asphalt := 0.0
	var g_dirt := 0.0
	var b_paddy := 0.0
	var a_bund := 0.0

	var rx := get_river_x(z)
	var dist_river := absf(x - rx)

	# Đường nhựa rộng 9m
	var dist_asphalt := absf(z - get_asphalt_road_z(x))
	if dist_asphalt < 6.5 and dist_river > 26.0:
		r_asphalt = 1.0 - smoothstep(3.8, 6.5, dist_asphalt)

	# Đường đất làng rộng 5m nối từ đường nhựa vào khu dân cư
	if z > -150.0 and z < 160.0:
		var dist_dirt := absf(x - get_village_road_x(z))
		if dist_dirt < 4.5:
			g_dirt = 1.0 - smoothstep(2.2, 4.5, dist_dirt)

	# Vùng ruộng lúa đồng bằng (đất thấp phẳng, nằm ngoài đường và sông)
	if h > WATER_LEVEL + 1.5 and h < 6.0 and dist_river > 38.0 and r_asphalt < 0.2 and g_dirt < 0.2:
		# Tạo ô ruộng có bờ ruộng rõ ràng theo địa hình
		var gx := absf(fposmod(x + sin(z * 0.02) * 4.0, 32.0) - 16.0)
		var gz := absf(fposmod(z + cos(x * 0.02) * 4.0, 26.0) - 13.0)
		var is_paddy_region := (x > -260.0 and x < 280.0 and z > -120.0 and z < 260.0)
		if is_paddy_region and not is_in_village_zone(x, z):
			b_paddy = 0.85
			if gx > 14.8 or gz > 11.9:
				a_bund = 0.90

	return Color(r_asphalt, g_dirt, b_paddy, a_bund)

func is_in_village_zone(x: float, z: float) -> bool:
	return Vector2(x, z).distance_to(Vector2(150.0, 85.0)) < 95.0

func build_terrain(pbr_lib: PBRMaterialLibrary) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var step := MAP_SIZE / float(GRID_RES)
	var heights := PackedFloat32Array()
	var splats := PackedColorArray()
	var count := (GRID_RES + 1) * (GRID_RES + 1)
	heights.resize(count)
	splats.resize(count)

	for iz in range(GRID_RES + 1):
		var z := -MAP_HALF + iz * step
		for ix in range(GRID_RES + 1):
			var x := -MAP_HALF + ix * step
			var idx := iz * (GRID_RES + 1) + ix
			var h := get_height(x, z)
			heights[idx] = h
			splats[idx] = _get_splat_color(x, z, h)

	for iz in range(GRID_RES):
		for ix in range(GRID_RES):
			var i00 := iz * (GRID_RES + 1) + ix
			var i10 := i00 + 1
			var i01 := i00 + (GRID_RES + 1)
			var i11 := i01 + 1

			var x0 := -MAP_HALF + ix * step
			var x1 := x0 + step
			var z0 := -MAP_HALF + iz * step
			var z1 := z0 + step

			var v00 := Vector3(x0, heights[i00], z0)
			var v10 := Vector3(x1, heights[i10], z0)
			var v01 := Vector3(x0, heights[i01], z1)
			var v11 := Vector3(x1, heights[i11], z1)

			st.set_color(splats[i00]); st.add_vertex(v00)
			st.set_color(splats[i10]); st.add_vertex(v10)
			st.set_color(splats[i01]); st.add_vertex(v01)

			st.set_color(splats[i10]); st.add_vertex(v10)
			st.set_color(splats[i11]); st.add_vertex(v11)
			st.set_color(splats[i01]); st.add_vertex(v01)

	st.generate_normals()
	st.generate_tangents()

	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = "RedRiverDeltaTerrain"
	mesh_inst.mesh = st.commit()
	mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/vietnam_terrain_pbr.gdshader")
	mat.set_shader_parameter("water_level", WATER_LEVEL)
	_bind_terrain_textures(mat, pbr_lib)
	mesh_inst.material_override = mat
	return mesh_inst

func _bind_terrain_textures(mat: ShaderMaterial, pbr_lib: PBRMaterialLibrary) -> void:
	for tex_name in ["grass", "soil", "mud", "rock", "asphalt"]:
		var alb := pbr_lib.load_texture_or_null(tex_name, "albedo")
		if alb:
			mat.set_shader_parameter("use_%s_tex" % tex_name, true)
			mat.set_shader_parameter("%s_albedo" % tex_name, alb)
		var nrm := pbr_lib.load_texture_or_null(tex_name, "normal")
		if nrm and tex_name in ["grass", "soil", "rock"]:
			mat.set_shader_parameter("%s_normal" % tex_name, nrm)

func build_river() -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = Vector2(MAP_SIZE, MAP_SIZE)
	plane.subdivide_width = 110
	plane.subdivide_depth = 110

	var water := MeshInstance3D.new()
	water.name = "RedRiverWater"
	water.mesh = plane
	water.position.y = WATER_LEVEL
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/vietnam_river_pbr.gdshader")
	water.material_override = mat
	return water
