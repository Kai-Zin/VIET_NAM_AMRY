extends Node3D

@onready var terrain_builder := TerrainBuilder.new()
@onready var foliage_spawner := FoliageSpawner.new()
@onready var village_builder := VillageBuilder.new()

func _ready() -> void:
	add_child(terrain_builder)
	add_child(foliage_spawner)
	add_child(village_builder)

	var terrain_mesh := terrain_builder.build_terrain_mesh()
	var river_mesh := terrain_builder.build_river_mesh()
	add_child(terrain_mesh)
	add_child(river_mesh)

	var village_centers := village_builder.spawn_villages(terrain_builder)
	foliage_spawner.spawn_foliage(terrain_builder, village_centers)
