@icon("../resources/icons/st_ico_mesh.svg")
@tool
class_name STMesh extends MeshInstance3D

#region Constants
const NAME: StringName = &"STMesh"
#endregion

#region Exports
@export_storage var shaper: Node2D
#endregion

#region Private Methods
func _to_string() -> String:
	return "%s(shaper: %s)" % [NAME, str(shaper.name) if shaper != null else "<none>"]
#endregion
