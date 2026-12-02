@icon("resources/icons/st_rigid_container_data.svg")
@tool
class_name STRigidContainerData extends Resource

#region Constants
const NAME: String = "STRigidContainerData"
#endregion

#region Exports
@export_group("Geometry", "geometry_")
@export_range(-100.0, 100.0, 0.001, "or_greater", "or_less") var geometry_distance: float
@export var geometry_position_offset: Vector3
@export_range(
	ShaperTech.MIN_GEOMETRY_SCALE, ShaperTech.MAX_GEOMETRY_SCALE, ShaperTech.MIN_GEOMETRY_SCALE,
	"or_greater"
	) var geometry_scale: float = ShaperTech.DEFAULT_GEOMETRY_SCALE

@export_group("Body", "body_")
@export_range(0.001, 1000.0, 0.001, "or_greater") var body_mass: float = 1.0
@export_range(0.0, 8.0, 0.001, "or_greater") var body_gravity_scale: float = 1.0
@export_range(0.0, 1.0, 0.001, "or_greater") var body_linear_damp: float
@export_range(0.0, 1.0, 0.001, "or_greater") var body_angular_damp: float
@export var body_physics_material_override: PhysicsMaterial
@export var body_freeze: bool
@export var body_lock_rotation: bool
@export var body_continuous_cd: bool
@export var body_can_sleep: bool = true
@export var body_contact_monitor: bool
@export_range(0, 64, 1, "or_greater") var body_max_contacts_reported: int

@export_group("Collision", "collision_")
@export_flags_3d_physics var collision_layer: int = ShaperTech.DEFAULT_COLLISION_LAYER
@export_flags_3d_physics var collision_mask: int = ShaperTech.DEFAULT_COLLISION_MASK
#endregion

#region Private Methods
func _to_string() -> String:
	return "%s(mass: %.2f, scale: %.2f)" % [NAME, body_mass, geometry_scale]
#endregion
