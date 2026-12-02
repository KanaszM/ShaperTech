@icon("resources/icons/st_rigid_body_3d.svg")
@tool
class_name STRigidBody3D extends RigidBody3D

#region Constants
const NAME: String = "STRigidBody3D"
#endregion

#region Exports
@export_storage var shaper: Node2D
#endregion

#region Private Methods
func _to_string() -> String:
	return "%s(shaper: %s)" % [NAME, str(shaper.name) if shaper != null else "<none>"]
#endregion
