@icon("../resources/icons/st_ico_static_body.svg")
@tool
class_name STStaticBody extends StaticBody3D

#region Constants
const NAME: StringName = &"STStaticBody"
#endregion

#region Exports
@export_storage var origin: MeshInstance3D
@export var surface_profile: STSurfaceProfile
#endregion

#region Private Methods
func _to_string() -> String:
	return "%s(origin: %s, surface_profile: %s)" % [
		NAME,
		str(origin.name) if origin != null else "<none>",
		str(surface_profile) if surface_profile != null else "<none>",
		]
#endregion
