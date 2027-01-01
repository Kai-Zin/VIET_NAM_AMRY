class_name PrototypeGraphicsManager
extends Node

enum Preset { MEDIUM = 0, HIGH = 1, ULTRA = 2 }

signal settings_changed()

var current_preset: Preset = Preset.HIGH
var shadows_enabled: bool = true
var ssao_enabled: bool = true
var exposure: float = 0.92
var saturation: float = 0.84

var world_env: WorldEnvironment = null
var sun_light: DirectionalLight3D = null

func setup(env_node: WorldEnvironment, sun_node: DirectionalLight3D) -> void:
	world_env = env_node
	sun_light = sun_node
	apply_preset(Preset.HIGH)

func apply_preset(preset: Preset) -> void:
	current_preset = preset
	var vp := get_viewport()
	if not vp:
		return

	# Khắc phục lỗi mờ: KHÔNG bao giờ giảm render scale ở High và Ultra
	match preset:
		Preset.MEDIUM:
			vp.scaling_3d_scale = 0.90
			vp.msaa_3d = Viewport.MSAA_2X
			RenderingServer.directional_shadow_atlas_set_size(2048, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
			ssao_enabled = false
		Preset.HIGH:
			vp.scaling_3d_scale = 1.0
			vp.msaa_3d = Viewport.MSAA_4X
			RenderingServer.directional_shadow_atlas_set_size(4096, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
			ssao_enabled = true
		Preset.ULTRA:
			vp.scaling_3d_scale = 1.0
			vp.msaa_3d = Viewport.MSAA_4X
			RenderingServer.directional_shadow_atlas_set_size(4096, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
			ssao_enabled = true

	_apply_environment_and_lights()
	settings_changed.emit()

func set_shadows_enabled(enabled: bool) -> void:
	shadows_enabled = enabled
	_apply_environment_and_lights()
	settings_changed.emit()

func set_ssao_enabled(enabled: bool) -> void:
	ssao_enabled = enabled
	_apply_environment_and_lights()
	settings_changed.emit()

func set_exposure(val: float) -> void:
	exposure = clampf(val, 0.4, 1.8)
	_apply_environment_and_lights()

func set_saturation(val: float) -> void:
	saturation = clampf(val, 0.4, 1.4)
	_apply_environment_and_lights()

func _apply_environment_and_lights() -> void:
	if sun_light:
		sun_light.shadow_enabled = shadows_enabled
		sun_light.directional_shadow_max_distance = 320.0 if current_preset != Preset.MEDIUM else 200.0
	if world_env and world_env.environment:
		var env := world_env.environment
		env.tonemap_exposure = exposure
		env.adjustment_enabled = true
		env.adjustment_saturation = saturation
		env.adjustment_contrast = 1.06
		env.adjustment_brightness = 0.98
		# Tắt hoàn toàn các hiệu ứng gây mờ toàn màn hình
		env.glow_enabled = false
		env.ssao_enabled = ssao_enabled
		if ssao_enabled:
			env.ssao_radius = 1.8
			env.ssao_intensity = 1.45
			env.ssao_power = 1.5

func get_render_resolution_text() -> String:
	var vp := get_viewport()
	if not vp:
		return "N/A"
	var sz := vp.get_visible_rect().size
	var sc := vp.scaling_3d_scale
	return "%dx%d (%.0f%%)" % [int(sz.x * sc), int(sz.y * sc), sc * 100.0]
