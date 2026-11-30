@tool
class_name STUtilsHierarchy extends RefCounted

#region Static Methods
static func has_container_ancestor(origin: Node) -> bool:
	var ancestor: Node = origin.get_parent()
	
	while ancestor != null:
		if ancestor is STContainer:
			return true
		
		ancestor = ancestor.get_parent()
	
	return false


static func get_container_height_offset(origin: Node) -> float:
	var height_offset: float = 0.0
	var ancestor: Node = origin.get_parent()
	
	while ancestor != null:
		if ancestor is STContainer:
			height_offset += (ancestor as STContainer).height_offset
		
		ancestor = ancestor.get_parent()
	
	return height_offset


static func get_container_modulate(origin: Node) -> Color:
	var modulate: Color = Color.WHITE
	var ancestor: Node = origin.get_parent()
	
	while ancestor != null:
		if ancestor is STContainer:
			modulate *= (ancestor as STContainer).modulate
		
		ancestor = ancestor.get_parent()
	
	return modulate


static func get_container_rotation(origin: Node) -> float:
	var rotation_value: float = 0.0
	var ancestor: Node = origin.get_parent()
	
	while ancestor != null:
		if ancestor is STContainer:
			rotation_value += (ancestor as STContainer).rotation
		
		ancestor = ancestor.get_parent()
	
	return rotation_value


static func get_container_terrain_layer_auto_height(layer: STTerrainLayer) -> float:
	var parent_node: Node = layer.get_parent()
	
	if not parent_node is STTerrainContainer:
		return 0.0
	
	var container: STTerrainContainer = parent_node as STTerrainContainer
	
	if not container.layers_auto_height_enabled:
		return 0.0
	
	var index: int = 0
	
	for child: Node in container.get_children():
		if child == layer:
			break
		
		if child is STTerrainLayer:
			index += 1
	
	return index * container.layers_auto_height_step


static func get_container_terrain_slope_percentage(origin: Node) -> float:
	var slope_percentage: float = 0.0
	var ancestor: Node = origin.get_parent()
	
	while ancestor != null:
		if ancestor is STTerrainContainer:
			slope_percentage += (ancestor as STTerrainContainer).slope_percentage
		
		ancestor = ancestor.get_parent()
	
	return slope_percentage


static func get_container_terrain_slope_segments(origin: Node) -> int:
	var slope_segments: int = 0
	var ancestor: Node = origin.get_parent()
	
	while ancestor != null:
		if ancestor is STTerrainContainer:
			slope_segments += (ancestor as STTerrainContainer).slope_segments
		
		ancestor = ancestor.get_parent()
	
	return slope_segments


static func get_container_terrain_slope_curve_value(origin: Node) -> float:
	var slope_curve_value: float = 0.0
	var ancestor: Node = origin.get_parent()
	
	while ancestor != null:
		if ancestor is STTerrainContainer:
			slope_curve_value += (ancestor as STTerrainContainer).slope_curve_value
		
		ancestor = ancestor.get_parent()
	
	return slope_curve_value


static func get_container_terrain_slope_curve_strength(origin: Node) -> float:
	var slope_curve_strength: float = 0.0
	var ancestor: Node = origin.get_parent()
	
	while ancestor != null:
		if ancestor is STTerrainContainer:
			slope_curve_strength += (ancestor as STTerrainContainer).slope_curve_strength
		
		ancestor = ancestor.get_parent()
	
	return slope_curve_strength


static func get_node2d_ancestor(origin: Node) -> Node2D:
	var ancestor: Node = origin.get_parent()
	
	while ancestor != null:
		if ancestor is Node2D:
			return ancestor as Node2D
		
		ancestor = ancestor.get_parent()
	
	return null


static func get_parent_origin(
	origin: Node2D, parent: Node, sync_position: bool, geometry_scale: float
	) -> Vector2:
		if not sync_position:
			return origin.global_position
		
		if parent is Control:
			return (parent as Control).global_position
		
		if parent is Node2D:
			return (parent as Node2D).global_position
		
		if parent is Node3D and geometry_scale > 0.0:
			var parent_position: Vector3 = (parent as Node3D).global_position
			
			return (
				origin.global_position
				+ Vector2(parent_position.x, parent_position.z)
				/ geometry_scale
				)
		
		return origin.global_position
#endregion
