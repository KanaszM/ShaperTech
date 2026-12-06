@icon("../resources/icons/st_ico_pivot_3d.svg")
@tool
class_name STPivot3D extends Node3D

#region Constants
const NAME: StringName = &"STPivot3D"
#endregion

#region Exports
@export_storage var shaper: Node2D

@export_group("ID", "id_")
@export var id_index: int
#endregion

#region Public Methods
static func get_all_nodes() -> Array[STPivot3D]:
	return Array(
		STUtilsNodes.get_nodes_in_group(NAME), TYPE_OBJECT, &"Node3D", STPivot3D
		) as Array[STPivot3D]


static func get_all_nodes_by_index(index: int) -> Array[STPivot3D]:
	return get_all_nodes().filter(
		func(node: STPivot3D) -> bool: return node.id_index == index
		)


func build() -> void:
	pass
#endregion

#region Private Methods
func _ready() -> void:
	add_to_group(NAME)


func _to_string() -> String:
	return "%s(shaper: %s)" % [NAME, str(shaper.name) if shaper != null else "<none>"]
#endregion
