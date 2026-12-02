@icon("resources/icons/st_container.svg")
@tool
class_name STContainer extends Node2D

#region Constants
const NAME: String = "STContainer"
#endregion

#region Exports
@export_tool_button("Build", ShaperTech.ICON_TOOL_BUILD) var tool_call_build: Callable = build
@export var height_offset: float
@export var build_on_ready: bool = true

@export_group("Pivot", "pivot_")
@export var pivot_shared_node: Node3D
#endregion

#region Public Methods
func build() -> void:
	STUtilsNodes.build_children(self, pivot_shared_node)
	
	if not Engine.is_editor_hint():
		modulate = Color.TRANSPARENT
#endregion

#region Private Methods
func _ready() -> void:
	if build_on_ready:
		build()


func _to_string() -> String:
	return "%s(children: %d, height_offset: %.2f)" % [NAME, get_child_count(), height_offset]
#endregion
