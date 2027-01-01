extends Node3D

@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var sun_light: DirectionalLight3D = $SunLight
@onready var debug_hud: CanvasLayer = $GraphicsDebugHUD

var gfx_mgr := PrototypeGraphicsManager.new()
var pbr_lib := PBRMaterialLibrary.new()
var map_builder := PrototypeMapBuilder.new()
var asset_spawner := PrototypeAssetSpawner.new()

func _ready() -> void:
	add_child(gfx_mgr)
	add_child(pbr_lib)
	add_child(map_builder)
	add_child(asset_spawner)

	gfx_mgr.setup(world_env, sun_light)
	pbr_lib.load_all()

	add_child(map_builder.build_terrain(pbr_lib))
	add_child(map_builder.build_river())
	asset_spawner.spawn_all(map_builder, pbr_lib)

	if debug_hud and debug_hud.has_method("bind_systems"):
		debug_hud.bind_systems(gfx_mgr, pbr_lib, asset_spawner)
