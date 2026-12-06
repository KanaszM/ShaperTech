@icon("../resources/icons/st_ico_terrain_blend_layer.svg")
@tool
class_name STTerrainBlendLayer extends Resource

#region Constants
const NAME: StringName = &"STTerrainBlendLayer"
#endregion

#region Exports
@export var texture: Texture2D
@export_range(0.0, 1.0, 0.001) var height_threshold: float
@export var tile_scale: Vector2 = Vector2.ONE
#endregion

#region Private Methods
func _to_string() -> String:
	return "%s(threshold: %.2f, tile_scale: %s)" % [NAME, height_threshold, tile_scale]
#endregion
