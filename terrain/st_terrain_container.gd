@icon("../resources/icons/st_terrain_container.svg")
@tool
class_name STTerrainContainer extends STContainer

#region Constants
const NAME: String = "STTerrainContainer"
#endregion

#region Private Methods
func _to_string() -> String:
	return "%s(children: %d, height_offset: %.2f)" % [NAME, get_child_count(), height_offset]
#endregion
