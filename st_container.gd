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
#endregion

#region Public Methods
func build() -> void:
	_build_children(self)
	
	if not Engine.is_editor_hint():
		modulate = Color.TRANSPARENT
#endregion

#region Private Methods
func _ready() -> void:
	if build_on_ready:
		build()


func _build_children(origin: Node) -> void:
	for child: Node in origin.get_children():
		if child is STContainer:
			(child as STContainer).build()
			continue
		
		if child is STPolygon:
			(child as STPolygon).build()
		
		elif child is STSlope:
			(child as STSlope).build()
		
		elif child is STWall:
			(child as STWall).build()
		
		elif child is STFloor:
			(child as STFloor).build()
		
		elif child is STAnchor3D:
			(child as STAnchor3D).build()
		
		elif child is STMarker:
			(child as STMarker).build()
		
		elif child is STTrigger:
			(child as STTrigger).build()
		
		_build_children(child)


func _to_string() -> String:
	return "%s(children: %d, height_offset: %.2f)" % [NAME, get_child_count(), height_offset]
#endregion
