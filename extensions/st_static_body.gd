@tool
class_name STStaticBody extends StaticBody3D

#region Constants
const NAME: StringName = &"STStaticBody"
#endregion

#region Exports
@export_storage var origin: MeshInstance3D
@export var surface_profile: STSurfaceProfile
#endregion
