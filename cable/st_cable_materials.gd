@icon("../resources/icons/st_ico_cable_materials.svg")
@tool
class_name STCableMaterials extends Resource

#region Constants
const NAME: StringName = &"STCableMaterials"
#endregion

#region Exports (Surface)
@export_group("Surface", "surface_")
@export var surface_profile: STSurfaceProfile
#endregion

#region Exports / Constants (Cable)
@export_group("Cable", "cable_")
@export var cable_type: ShaperTech.MaterialType
@export var cable_material: Material
@export var cable_reverse_faces_mode: ShaperTech.MaterialReverseFacesMode
@export var cable_tile_horizontal: bool = true
@export var cable_tile_vertical: bool = true
@export var cable_texture_direction: Vector2 = Vector2.RIGHT
@export_range(-360.0, 360.0, 1.0, "degrees") var cable_rotation: float
@export var cable_modulate: Color = Color.WHITE
#endregion

#region Public Methods (Cable)
func get_cable_material() -> Material:
	return STUtilsMaterials.get_material(cable_type, cable_material)


func get_cable_reverse_faces_mode() -> ShaperTech.MaterialReverseFacesMode:
	return cable_reverse_faces_mode


func get_cable_rotation() -> float:
	return cable_rotation


func get_cable_tile_horizontal() -> bool:
	return cable_tile_horizontal


func get_cable_tile_vertical() -> bool:
	return cable_tile_vertical


func get_cable_texture_direction() -> Vector2:
	return cable_texture_direction


func get_cable_modulate() -> Color:
	return cable_modulate
#endregion

#region Private Methods
func _to_string() -> String:
	return "%s(cable: %s)" % [NAME, ShaperTech.MaterialType.keys()[cable_type]]
#endregion
