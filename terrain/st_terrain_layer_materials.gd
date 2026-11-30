@icon("../resources/icons/st_terrain_layer_materials.svg")
@tool
class_name STTerrainLayerMaterials extends Resource

#region Constants
const NAME: String = "STTerrainLayerMaterials"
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

#region Exports / Constants (Sides)
@export_group("Sides", "sides_")
@export var sides_type: ShaperTech.MaterialType
@export var sides_material: Material
@export var sides_reverse_faces_mode: ShaperTech.MaterialReverseFacesMode = (
	ShaperTech.MaterialReverseFacesMode.AUTOMATIC
	)
@export var sides_tile_horizontal: bool = true
@export var sides_tile_vertical: bool = true
@export var sides_texture_direction: Vector2 = Vector2.RIGHT
@export_range(-360.0, 360.0, 1.0, "degrees") var sides_rotation: float
@export var sides_modulate: Color = Color.WHITE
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

#region Public Methods (Sides)
func get_sides_material() -> Material:
	return STUtilsMaterials.get_material(sides_type, sides_material)


func get_sides_reverse_faces_mode() -> ShaperTech.MaterialReverseFacesMode:
	return sides_reverse_faces_mode


func get_sides_rotation() -> float:
	return sides_rotation


func get_sides_tile_horizontal() -> bool:
	return sides_tile_horizontal


func get_sides_tile_vertical() -> bool:
	return sides_tile_vertical


func get_sides_texture_direction() -> Vector2:
	return sides_texture_direction


func get_sides_modulate() -> Color:
	return sides_modulate
#endregion

#region Private Methods
func _to_string() -> String:
	return "%s(top: %s, sides: %s)" % [
		NAME,
		ShaperTech.MaterialType.keys()[top_type],
		ShaperTech.MaterialType.keys()[sides_type],
		]
#endregion
