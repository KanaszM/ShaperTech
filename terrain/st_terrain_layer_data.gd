@icon("../resources/icons/st_terrain_layer_data.svg")
@tool
class_name STTerrainLayerData extends Resource

#region Constants
const NAME: String = "STTerrainLayerData"
#endregion

#region Exports
@export_group("Geometry", "geometry_")
@export_range(0.0, 1000.0, 0.001, "or_greater") var geometry_height: float
@export_range(-360.0, 360.0, 1.0, "degrees") var geometry_rotation: float
@export var geometry_position_offset: Vector3
@export var geometry_sync_visibility: bool = true
@export_range(
	ShaperTech.MIN_GEOMETRY_SCALE, ShaperTech.MAX_GEOMETRY_SCALE, ShaperTech.MIN_GEOMETRY_SCALE,
	"or_greater"
	) var geometry_scale: float = ShaperTech.DEFAULT_GEOMETRY_SCALE

@export_group("Slope", "slope_")
@export_range(0.0, 1.0, 0.01) var slope_percentage: float
@export_range(1, 16, 1) var slope_segments: int = 1

@export_subgroup("Curve", "slope_curve_")
@export_range(-1.0, 1.0, 0.001) var slope_curve_value: float
@export_range(1.0, 8.0, 0.01, "or_greater") var slope_curve_strength: float = 3.0

@export_group("Collision", "collision_")
@export var collision_enabled: bool = true
@export var collision_enabled_in_editor: bool
@export_flags_3d_physics var collision_layer: int = ShaperTech.DEFAULT_COLLISION_LAYER
@export_flags_3d_physics var collision_mask: int = ShaperTech.DEFAULT_COLLISION_MASK
#endregion

#region Private Methods
func _to_string() -> String:
	return "%s(height: %.2f, scale: %.2f)" % [NAME, geometry_height, geometry_scale]
#endregion
