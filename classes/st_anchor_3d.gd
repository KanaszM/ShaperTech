@icon("../resources/icons/st_ico_anchor_3d.svg")
@tool
class_name STAnchor3D extends Node3D

#region Constants
const NAME: StringName = &"STAnchor3D"
#endregion

#region Exports
@export_tool_button("Build", ShaperTech.ICON_TOOL_BUILD) var tool_call_build: Callable = build
@export var height_offset: float
@export var position_offset: Vector3
@export_range(
	ShaperTech.BOUNDS_GEOMETRY_SCALE.x,
	ShaperTech.BOUNDS_GEOMETRY_SCALE.y,
	ShaperTech.BOUNDS_GEOMETRY_SCALE.z,
	"or_greater"
	) var geometry_scale: float = ShaperTech.DEFAULT_GEOMETRY_SCALE

@export_group("ID", "id_")
@export var id_index: int
#endregion

#region Public Methods
static func get_all_nodes() -> Array[STAnchor3D]:
	return Array(
		STUtilsNodes.get_nodes_in_group(NAME), TYPE_OBJECT, &"Node3D", STAnchor3D
		) as Array[STAnchor3D]


static func get_all_nodes_by_index(index: int) -> Array[STAnchor3D]:
	return get_all_nodes().filter(
		func(node: STAnchor3D) -> bool: return node.id_index == index
		)


func build() -> void:
	var ancestor: Node2D = STUtilsHierarchy.get_node2d_ancestor(self)
	
	if ancestor == null:
		return
	
	var origin: Vector2 = ancestor.global_position
	
	position = Vector3(
		origin.x / geometry_scale,
		height_offset + STUtilsHierarchy.get_container_height_offset(self),
		origin.y / geometry_scale,
		) + position_offset
	rotation.y = -STUtilsHierarchy.get_container_rotation(self)
	visible = ancestor.is_visible_in_tree()
	STUtilsNodes.build_children(self, null, null, true)
#endregion

#region Private Methods
func _ready() -> void:
	add_to_group(NAME)


func _to_string() -> String:
	return "%s(scale: %.2f)" % [NAME, geometry_scale]
#endregion
