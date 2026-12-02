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
		
		elif ancestor is STRigidContainer:
			height_offset += (ancestor as STRigidContainer).height_offset
		
		ancestor = ancestor.get_parent()
	
	return height_offset


static func get_container_modulate(origin: Node) -> Color:
	var modulate: Color = Color.WHITE
	var ancestor: Node = origin.get_parent()
	
	while ancestor != null:
		if ancestor is STContainer:
			modulate *= (ancestor as STContainer).modulate
		
		elif ancestor is STRigidContainer:
			modulate *= (ancestor as STRigidContainer).modulate
		
		ancestor = ancestor.get_parent()
	
	return modulate


static func get_container_rotation(origin: Node) -> float:
	var rotation_value: float = 0.0
	var ancestor: Node = origin.get_parent()
	
	while ancestor != null:
		if ancestor is STContainer:
			rotation_value += (ancestor as STContainer).rotation
		
		elif ancestor is STRigidContainer:
			rotation_value += (ancestor as STRigidContainer).rotation
		
		ancestor = ancestor.get_parent()
	
	return rotation_value


static func get_rigid_container_convex_max_hulls(origin: Node) -> int:
	var ancestor: Node = origin.get_parent()
	
	while ancestor != null:
		if ancestor is STRigidContainer:
			return (ancestor as STRigidContainer).data.collision_convex_max_hulls
		
		ancestor = ancestor.get_parent()
	
	return 0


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
