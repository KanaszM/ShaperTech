@icon("../resources/icons/st_ico_polygon_data.svg")
@tool
class_name STPolygonData extends Resource

#region Constants
const NAME: StringName = &"STPolygonData"

const DEFAULT_EDITOR_COLOR: Color = Color("0c5d7a")
#endregion

#region Exports
@export_group("Geometry", "geometry_")
@export_range(-100.0, 100.0, 0.001, "or_greater", "or_less") var geometry_distance: float
@export_range(0.0, 100.0, 0.001, "or_greater") var geometry_height: float
@export_range(-360.0, 360.0, 1.0, "degrees") var geometry_rotation: float
@export var geometry_position_offset: Vector3
@export var geometry_sync_visibility: bool = true
@export_range(
	ShaperTech.BOUNDS_GEOMETRY_SCALE.x,
	ShaperTech.BOUNDS_GEOMETRY_SCALE.y,
	ShaperTech.BOUNDS_GEOMETRY_SCALE.z,
	"or_greater"
	) var geometry_scale: float = ShaperTech.DEFAULT_GEOMETRY_SCALE

@export_subgroup("Skew", "geometry_skew_")
@export_range(-10.0, 10.0, 0.001, "or_greater", "or_less") var geometry_skew_top_x: float
@export_range(-10.0, 10.0, 0.001, "or_greater", "or_less") var geometry_skew_top_y: float
@export_range(-10.0, 10.0, 0.001, "or_greater", "or_less") var geometry_skew_bottom_x: float
@export_range(-10.0, 10.0, 0.001, "or_greater", "or_less") var geometry_skew_bottom_y: float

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
	return geometry_distance + geometry_height
#endregion

#region Private Methods
func _to_string() -> String:
	return "%s(height: %.2f, scale: %.2f)" % [NAME, geometry_height, geometry_scale]
#endregion
