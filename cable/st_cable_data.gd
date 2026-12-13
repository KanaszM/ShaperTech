@icon("../resources/icons/st_ico_cable_data.svg")
@tool
class_name STCableData extends Resource

#region Constants
const NAME: StringName = &"STCableData"

const POINT_COUNT: int = 2
const BOUNDS_SIDES: Vector3i = Vector3i(3, 32, 1)
#endregion

#region Exports
@export_group("Geometry", "geometry_")
@export_range(-100.0, 100.0, 0.001, "or_greater", "or_less") var geometry_distance: float
@export_range(-100.0, 100.0, 0.001, "or_greater", "or_less") var geometry_height_start: float
@export_range(-100.0, 100.0, 0.001, "or_greater", "or_less") var geometry_height_end: float
@export_range(0.0, 100.0, 0.001, "or_greater") var geometry_sag: float = 1.0
@export_range(-360.0, 360.0, 1.0, "degrees") var geometry_rotation: float
@export var geometry_position_offset: Vector3
@export var geometry_sync_visibility: bool = true
@export_range(
	ShaperTech.BOUNDS_GEOMETRY_SCALE.x,
	ShaperTech.BOUNDS_GEOMETRY_SCALE.y,
	ShaperTech.BOUNDS_GEOMETRY_SCALE.z,
	"or_greater"
	) var geometry_scale: float = ShaperTech.DEFAULT_GEOMETRY_SCALE

@export_subgroup("Tube", "geometry_tube_")
@export_range(0.001, 10.0, 0.001, "or_greater") var geometry_tube_radius: float = 0.05
@export_range(
	BOUNDS_SIDES.x, BOUNDS_SIDES.y, BOUNDS_SIDES.z, "or_greater"
	) var geometry_tube_sides: int = 8
@export_range(1.0, 64.0, 1.0, "or_greater") var geometry_tube_segments: int = 16
@export var geometry_tube_caps_enabled: bool = true

@export_subgroup("Wind", "geometry_wind_")
@export var geometry_wind_enabled: bool = true
@export_range(0.0, 10.0, 0.001, "or_greater") var geometry_wind_strength: float = 0.15
@export_range(0.0, 10.0, 0.001, "or_greater") var geometry_wind_speed: float = 1.0
@export_range(0.0, 1.0, 0.001) var geometry_wind_turbulence: float = 0.35
@export var geometry_wind_direction: Vector3 = Vector3.RIGHT

@export_group("Surface", "surface_")
@export var surface_profile: STSurfaceProfile

@export_group("Collision", "collision_")
@export var collision_enabled: bool
@export var collision_enabled_in_editor: bool
@export_flags_3d_physics var collision_layer: int = ShaperTech.DEFAULT_COLLISION_LAYER
@export_flags_3d_physics var collision_mask: int = ShaperTech.DEFAULT_COLLISION_MASK
#endregion

#region Public Methods
func get_top_position() -> float:
	return (
		geometry_distance
		+ maxf(geometry_height_start, geometry_height_end)
		+ geometry_tube_radius
		)
#endregion

#region Private Methods
func _to_string() -> String:
	return "%s(radius: %.2f, sag: %.2f, scale: %.2f)" % [
		NAME, geometry_tube_radius, geometry_sag, geometry_scale,
		]
#endregion
