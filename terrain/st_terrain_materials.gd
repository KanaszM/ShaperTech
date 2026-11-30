@icon("../resources/icons/st_terrain_materials.svg")
@tool
class_name STTerrainMaterials extends Resource

#region Constants
const NAME: String = "STTerrainMaterials"
#endregion

#region Exports / Constants (Top)
@export_group("Top", "top_")
@export var top_type: ShaperTech.MaterialType
@export var top_material: Material
@export var top_reverse_faces_mode: ShaperTech.MaterialReverseFacesMode
@export var top_tile_horizontal: bool = true
@export var top_tile_vertical: bool = true
@export var top_texture_direction: Vector2 = Vector2.RIGHT
@export_range(-360.0, 360.0, 1.0, "degrees") var top_rotation: float
@export var top_modulate: Color = Color.WHITE
#endregion

#region Public Methods (Top)
func get_top_material() -> Material:
	return STUtilsMaterials.get_material(top_type, top_material)


func get_top_reverse_faces_mode() -> ShaperTech.MaterialReverseFacesMode:
	return top_reverse_faces_mode


func get_top_rotation() -> float:
	return top_rotation


func get_top_tile_horizontal() -> bool:
	return top_tile_horizontal


func get_top_tile_vertical() -> bool:
	return top_tile_vertical


func get_top_texture_direction() -> Vector2:
	return top_texture_direction


func get_top_modulate() -> Color:
	return top_modulate
#endregion

#region Private Methods
func _to_string() -> String:
	return "%s(top: %s)" % [NAME, ShaperTech.MaterialType.keys()[top_type]]
#endregion
