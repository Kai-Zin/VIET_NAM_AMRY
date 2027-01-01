class_name PBRMaterialLibrary
extends Node

# Thư viện nạp vật liệu PBR thực tế (Albedo, Normal, Roughness, AO)
# Tự động tìm texture trong res://assets/textures/<ten_vat_lieu>/
const TEXTURE_ROOT := "res://assets/textures/"

const REQUIRED_MATERIALS := [
	"grass", "soil", "mud", "rock", "asphalt",
	"concrete", "roof_tile", "brick", "wood"
]

var loaded_texture_count: int = 0
var missing_materials: Array[String] = []
var materials_cache: Dictionary = {}

func load_all() -> void:
	loaded_texture_count = 0
	missing_materials.clear()
	materials_cache.clear()

	for mat_name in REQUIRED_MATERIALS:
		var mat := _build_pbr_material(mat_name)
		materials_cache[mat_name] = mat

func get_mat(mat_name: String) -> StandardMaterial3D:
	if materials_cache.has(mat_name):
		return materials_cache[mat_name]
	return StandardMaterial3D.new()

func load_texture_or_null(mat_name: String, map_type: String) -> Texture2D:
	var base := "%s%s/%s" % [TEXTURE_ROOT, mat_name, map_type]
	for ext in [".png", ".jpg", ".jpeg", ".webp"]:
		var path := base + ext
		if ResourceLoader.exists(path):
			return load(path) as Texture2D
	return null

func _build_pbr_material(mat_name: String) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var albedo := load_texture_or_null(mat_name, "albedo")
	var normal := load_texture_or_null(mat_name, "normal")
	var rough := load_texture_or_null(mat_name, "roughness")
	var ao := load_texture_or_null(mat_name, "ao")

	if albedo:
		mat.albedo_texture = albedo
		loaded_texture_count += 1
	else:
		missing_materials.append(mat_name)
		mat.albedo_color = _get_realistic_fallback_color(mat_name)

	if normal:
		mat.normal_enabled = true
		mat.normal_texture = normal
		mat.normal_scale = 1.0

	if rough:
		mat.roughness_texture = rough
		mat.roughness = 1.0
	else:
		mat.roughness = _get_fallback_roughness(mat_name)

	if ao:
		mat.ao_enabled = true
		mat.ao_texture = ao
		mat.ao_light_affect = 0.65

	mat.metallic = 0.0
	return mat

# Màu trung tính thực tế (chỉ dùng khi chưa tải texture PBR)
func _get_realistic_fallback_color(mat_name: String) -> Color:
	match mat_name:
		"grass": return Color(0.24, 0.29, 0.17)
		"soil": return Color(0.32, 0.26, 0.19)
		"mud": return Color(0.23, 0.20, 0.15)
		"rock": return Color(0.36, 0.36, 0.34)
		"asphalt": return Color(0.18, 0.19, 0.20)
		"concrete": return Color(0.54, 0.53, 0.50)
		"roof_tile": return Color(0.46, 0.21, 0.15)
		"brick": return Color(0.48, 0.28, 0.21)
		"wood": return Color(0.29, 0.21, 0.14)
	return Color(0.4, 0.4, 0.4)

func _get_fallback_roughness(mat_name: String) -> float:
	match mat_name:
		"mud": return 0.45
		"asphalt": return 0.82
		"concrete": return 0.88
		"roof_tile": return 0.72
		"rock": return 0.90
	return 0.85
