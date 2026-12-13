@icon("../resources/icons/st_ico_surface_profile.svg")
@tool
class_name STSurfaceProfile extends Resource

#region Constants
const NAME: StringName = &"STSurfaceProfile"
#endregion

#region Exports
@export var surface_id: StringName
#endregion

#region Private Methods
func _to_string() -> String:
	return "%s(surface_id: %s)" % [NAME, surface_id]
#endregion
