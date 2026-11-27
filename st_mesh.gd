@icon("resources/icons/st_mesh.svg")
@tool
class_name STMesh extends MeshInstance3D

#region Constants
const NAME: String = "STMesh"
#endregion

#region Exports
@export_storage var shaper: Node2D
#endregion

#region Private Methods
func _to_string() -> String:
	var shaper_name: String = shaper.name if shaper != null else "<none>"
	
	return "%s(shaper: %s)" % [NAME, shaper_name]
#endregion
