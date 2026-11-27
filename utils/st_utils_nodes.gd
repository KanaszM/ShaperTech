@tool
class_name STUtilsNodes extends RefCounted

#region Static Methods
static func add_generated_node(origin: Node, parent: Node) -> void:
	if (
		not is_instance_valid(origin) or not is_instance_valid(parent)
		or origin.is_queued_for_deletion() or parent.is_queued_for_deletion()
		):
			return
	
	parent.add_child(origin)


static func get_collision(origin: MeshInstance3D) -> StaticBody3D:
	if not is_instance_valid(origin):
		return null
	
	for child: Node in origin.get_children():
		if child is StaticBody3D:
			return child as StaticBody3D
	
	return null


static func get_collision_shape(origin: MeshInstance3D) -> CollisionShape3D:
	var collision_body: StaticBody3D = get_collision(origin)
	
	if not is_instance_valid(collision_body):
		return null
	
	for child: Node in collision_body.get_children():
		if child is CollisionShape3D:
			return child as CollisionShape3D
	
	return null


static func update_collision(
	origin: MeshInstance3D, enabled: bool, layer_value: int, mask_value: int
	) -> void:
		if not is_instance_valid(origin):
			return
		
		for child: Node in origin.get_children():
			if child is StaticBody3D:
				origin.remove_child(child)
				child.queue_free()
		
		if not enabled or origin.mesh == null or origin.mesh.get_surface_count() == 0:
			return
		
		var collision_body: StaticBody3D = StaticBody3D.new()
		var collision_shape: CollisionShape3D = CollisionShape3D.new()
		
		collision_body.collision_layer = layer_value
		collision_body.collision_mask = mask_value
		collision_shape.shape = origin.mesh.create_trimesh_shape()
		collision_body.add_child(collision_shape)
		add_generated_collision_node(collision_body, origin)


static func add_generated_collision_node(collision_body: StaticBody3D, parent: Node) -> void:
	if (
		not is_instance_valid(collision_body) or not is_instance_valid(parent)
		or collision_body.is_queued_for_deletion() or parent.is_queued_for_deletion()
		):
			return
	
	parent.add_child(collision_body)


static func update_mesh_node(origin: Node2D, parent: Node, mesh: STMesh) -> STMesh:
	if not is_instance_valid(mesh):
		for child: Node in parent.get_children():
			if child is STMesh and (child as STMesh).shaper == origin:
				mesh = child as STMesh
				break
	
	if not is_instance_valid(mesh):
		mesh = STMesh.new()
		mesh.shaper = origin
		add_generated_node(mesh, parent)
	
	else:
		mesh.mesh = null
	
	return mesh
#endregion
