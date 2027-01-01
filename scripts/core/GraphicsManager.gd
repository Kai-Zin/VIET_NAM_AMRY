extends Node

enum QualityLevel { LOW = 0, MEDIUM = 1, HIGH = 2, ULTRA = 3 }

signal quality_changed(level: QualityLevel)

var current_quality: QualityLevel = QualityLevel.HIGH

func _ready() -> void:
	# Mặc định khởi chạy ở mức High cho Android cấu hình cao
	call_deferred("apply_quality", QualityLevel.HIGH)

func apply_quality(level: QualityLevel) -> void:
	current_quality = level
	var vp := get_viewport()
	if not vp:
		return

	match level:
		QualityLevel.LOW:
			vp.scaling_3d_scale = 0.70
			vp.msaa_3d = Viewport.MSAA_DISABLED
			RenderingServer.directional_shadow_atlas_set_size(1024, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
		QualityLevel.MEDIUM:
			vp.scaling_3d_scale = 0.85
			vp.msaa_3d = Viewport.MSAA_2X
			RenderingServer.directional_shadow_atlas_set_size(2048, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
		QualityLevel.HIGH:
			vp.scaling_3d_scale = 1.0
			vp.msaa_3d = Viewport.MSAA_4X
			RenderingServer.directional_shadow_atlas_set_size(2048, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
		QualityLevel.ULTRA:
			vp.scaling_3d_scale = 1.0
			vp.msaa_3d = Viewport.MSAA_4X
			RenderingServer.directional_shadow_atlas_set_size(4096, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)

	quality_changed.emit(level)

func get_quality_name(level: QualityLevel) -> String:
	match level:
		QualityLevel.LOW: return "Low"
		QualityLevel.MEDIUM: return "Medium"
		QualityLevel.HIGH: return "High"
		QualityLevel.ULTRA: return "Ultra"
	return "High"
