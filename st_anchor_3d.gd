@icon("resources/icons/st_anchor_3d.svg")
@tool
class_name STAnchor3D extends Node3D

#region Constants
const NAME: String = "STAnchor3D"
#endregion

#region Exports
@export_tool_button("Build", ShaperTech.ICON_TOOL_BUILD) var tool_call_build: Callable = build
@export_range(
	ShaperTech.MIN_GEOMETRY_SCALE, ShaperTech.MAX_GEOMETRY_SCALE, ShaperTech.MIN_GEOMETRY_SCALE,
	"or_greater"
	) var geometry_scale: float = ShaperTech.DEFAULT_GEOMETRY_SCALE
#endregion

#region Public Methods
func build() -> void:
	var ancestor: Node2D = STUtilsHierarchy.get_node2d_ancestor(self)
	
	if ancestor == null:
		return
	
	var origin: Vector2 = ancestor.global_position
	
	position = Vector3(
		origin.x / geometry_scale,
		STUtilsHierarchy.get_container_height_offset(self),
		origin.y / geometry_scale,
		)
	rotation.y = -STUtilsHierarchy.get_container_rotation(self)
	visible = ancestor.is_visible_in_tree()
#endregion

#region Private Methods
func _to_string() -> String:
	return "%s(scale: %.2f)" % [NAME, geometry_scale]
#endregion
