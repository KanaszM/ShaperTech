@icon("../resources/icons/st_ico_terrain_data.svg")
@tool
class_name STTerrainData extends Resource

#region Constants
const NAME: StringName = &"STTerrainData"

const MAX_BLEND_LAYERS: int = 8
const BOUNDS_GRID_RESOLUTION: Vector3i = Vector3i(1, 256, 1)
#endregion

#region Exports
@export_group("Geometry", "geometry_")
@export var geometry_starting_height: float
@export_range(0.0, 1000.0, 0.001, "or_greater") var geometry_height_scale: float = 10.0
@export var geometry_position_offset: Vector3
@export var geometry_sync_visibility: bool = true
@export_range(
	ShaperTech.BOUNDS_GEOMETRY_SCALE.x,
	ShaperTech.BOUNDS_GEOMETRY_SCALE.y,
	ShaperTech.BOUNDS_GEOMETRY_SCALE.z,
	"or_greater"
	) var geometry_scale: float = ShaperTech.DEFAULT_GEOMETRY_SCALE

@export_group("Grid", "grid_")
@export_range(
	BOUNDS_GRID_RESOLUTION.x,
	BOUNDS_GRID_RESOLUTION.y,
	BOUNDS_GRID_RESOLUTION.z,
	"or_greater"
	) var grid_resolution_x: int = 32
@export_range(
	BOUNDS_GRID_RESOLUTION.x,
	BOUNDS_GRID_RESOLUTION.y,
	BOUNDS_GRID_RESOLUTION.z,
	"or_greater"
	) var grid_resolution_z: int = 32

@export_group("Surface", "surface_")
@export var surface_profile: STSurfaceProfile

@export_group("Collision", "collision_")
@export var collision_enabled: bool = true
@export var collision_enabled_in_editor: bool
@export_flags_3d_physics var collision_layer: int = ShaperTech.DEFAULT_COLLISION_LAYER
@export_flags_3d_physics var collision_mask: int = ShaperTech.DEFAULT_COLLISION_MASK
#endregion

#region Public Methods
func get_top_position() -> float:
	return geometry_starting_height + geometry_height_scale
#endregion

#region Private Methods
func _to_string() -> String:
	return "%s(starting_height: %.2f, height_scale: %.2f, scale: %.2f)" % [
		NAME, geometry_starting_height, geometry_height_scale, geometry_scale,
		]
#endregion
