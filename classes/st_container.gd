@icon("../resources/icons/st_ico_container.svg")
@tool
class_name STContainer extends Node2D

#region Constants
const NAME: StringName = &"STContainer"
#endregion

#region Exports
@export_tool_button("Build", ShaperTech.ICON_TOOL_BUILD) var tool_call_build: Callable = build
@export var height_offset: float
@export var build_on_editor_ready: bool = true

@export_group("Pivot", "pivot_")
@export var pivot_shared_node: Node3D

@export_group("Parent", "parent_")
@export var parent_custom_node: Node
@export var parent_sync_position: bool = true

@export_group("ID", "id_")
@export var id_index: int
#endregion

#region Private Variables
var _is_editor: bool
#endregion

#region Public Methods
static func get_all_nodes() -> Array[STContainer]:
	return Array(
		STUtilsNodes.get_nodes_in_group(NAME), TYPE_OBJECT, &"Node2D", STContainer
		) as Array[STContainer]


static func get_all_nodes_by_index(index: int) -> Array[STContainer]:
	return get_all_nodes().filter(
		func(node: STContainer) -> bool: return node.id_index == index
		)


func build() -> void:
	STUtilsNodes.build_children(self, pivot_shared_node, parent_custom_node, parent_sync_position)
	
	if not _is_editor:
		modulate = Color.TRANSPARENT
#endregion

#region Private Methods
func _ready() -> void:
	add_to_group(NAME)
	_is_editor = Engine.is_editor_hint()
	
	if _is_editor and build_on_editor_ready:
		build()


func _to_string() -> String:
	return "%s(children: %d, height_offset: %.2f)" % [NAME, get_child_count(), height_offset]
#endregion
