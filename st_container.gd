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
			if pivot_shared_node != null:
				(child as STPolygon).pivot_external = pivot_shared_node
			
			(child as STPolygon).build()
		
		elif child is STSlope:
			if pivot_shared_node != null:
				(child as STSlope).pivot_external = pivot_shared_node
			
			(child as STSlope).build()
		
		elif child is STWall:
			if pivot_shared_node != null:
				(child as STWall).pivot_external = pivot_shared_node
			
			(child as STWall).build()
		
		elif child is STFloor:
			if pivot_shared_node != null:
				(child as STFloor).pivot_external = pivot_shared_node
			
			(child as STFloor).build()
		
		elif child is STAnchor3D:
			(child as STAnchor3D).build()
		
		elif child is STMarker:
			(child as STMarker).build()
		
		elif child is STTrigger:
			if pivot_shared_node != null:
				(child as STTrigger).pivot_external = pivot_shared_node
			
			(child as STTrigger).build()
		
		elif child is STTerrain:
			if pivot_shared_node != null:
				(child as STTerrain).pivot_external = pivot_shared_node
			
			(child as STTerrain).build()
		
		_build_children(child)


func _to_string() -> String:
	return "%s(children: %d, height_offset: %.2f)" % [NAME, get_child_count(), height_offset]
#endregion
