@icon("../resources/icons/st_ico_clutter_data.svg")
@tool
class_name STClutterData extends Resource

#region Enums
enum SnapMode {DISABLED, BOTTOM, TOP, BOTH}
#endregion

#region Constants
const NAME: StringName = &"STClutterData"

const BOUNDS_FILL_COUNT: Vector3i = Vector3i(0, 128, 1)
#endregion

#region Exports
@export_group("Geometry", "geometry_")
@export_range(-100.0, 100.0, 0.001, "or_greater", "or_less") var geometry_distance: float
@export_range(-360.0, 360.0, 1.0, "degrees") var geometry_rotation: float
@export var geometry_position_offset: Vector3
@export_range(
	ShaperTech.BOUNDS_GEOMETRY_SCALE.x,
	ShaperTech.BOUNDS_GEOMETRY_SCALE.y,
	ShaperTech.BOUNDS_GEOMETRY_SCALE.z,
	"or_greater"
	) var geometry_scale: float = ShaperTech.DEFAULT_GEOMETRY_SCALE

@export_group("Fill", "fill_")
@export var fill_packs: Array[PackedScene]
@export_range(
	BOUNDS_FILL_COUNT.x, BOUNDS_FILL_COUNT.y, BOUNDS_FILL_COUNT.z, "or_greater"
	) var fill_min_count: int
@export_range(
	BOUNDS_FILL_COUNT.x, BOUNDS_FILL_COUNT.y, BOUNDS_FILL_COUNT.z, "or_greater"
	) var fill_max_count: int = 8
@export_range(0.0, 1000.0, 0.001, "or_greater") var fill_margin: float
@export var fill_seed: int

@export_group("Snap", "snap_")
@export var snap_mode: SnapMode
@export_range(0.0, 1.0, 0.001) var snap_randomness_chance: float = 0.5
@export_range(0.0, 1000.0, 0.001, "or_greater") var snap_max_detection_range: float = 100.0
@export_flags_3d_physics var snap_collision_mask: int = ShaperTech.DEFAULT_COLLISION_MASK
@export var snap_align_to_normal: bool
#endregion

#region Private Methods
func _to_string() -> String:
	return "%s(packs: %d, count: %d-%d)" % [
		NAME, fill_packs.size(), fill_min_count, fill_max_count,
		]
#endregion
