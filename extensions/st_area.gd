@icon("../resources/icons/st_ico_area.svg")
@tool
class_name STArea extends Area3D

#region Constants
const NAME: StringName = &"STArea"
#endregion

#region Exports
@export_storage var shaper: Node2D
#endregion

#region Private Methods
func _to_string() -> String:
	return "%s(shaper: %s)" % [NAME, str(shaper.name) if shaper != null else "<none>"]
#endregion
