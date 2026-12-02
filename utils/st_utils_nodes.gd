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
		
		var shaper: Node2D = (origin as STMesh).shaper if origin is STMesh else null
		var convex_max_hulls: int = (
			STUtilsHierarchy.get_rigid_container_convex_max_hulls(shaper) if shaper != null else 0
			)
		
		if convex_max_hulls > 0:
			var decomposition_settings: MeshConvexDecompositionSettings = (
				MeshConvexDecompositionSettings.new()
				)
			
			decomposition_settings.max_convex_hulls = convex_max_hulls
			origin.create_multiple_convex_collisions(decomposition_settings)
		
		else:
			var collision_body: StaticBody3D = StaticBody3D.new()
			var collision_shape: CollisionShape3D = CollisionShape3D.new()
			
			collision_shape.shape = origin.mesh.create_trimesh_shape()
			collision_body.add_child(collision_shape)
			add_generated_collision_node(collision_body, origin)
		
		for child: Node in origin.get_children():
			if child is StaticBody3D:
				(child as StaticBody3D).collision_layer = layer_value
				(child as StaticBody3D).collision_mask = mask_value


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


static func update_pivot_node(origin: Node2D, parent: Node, pivot: STPivot3D) -> STPivot3D:
	if not is_instance_valid(pivot):
		for child: Node in parent.get_children():
			if child is STPivot3D and (child as STPivot3D).shaper == origin:
				pivot = child as STPivot3D
				break
	
	if not is_instance_valid(pivot):
		pivot = STPivot3D.new()
		pivot.shaper = origin
		add_generated_node(pivot, parent)
	
	return pivot


static func update_pivot_parent(
	origin: Node2D, parent: Node, pivot_enabled: bool, pivot_external: Node3D, pivot: STPivot3D
	) -> STPivot3D:
		if pivot_external != null or not pivot_enabled:
			if is_instance_valid(pivot):
				pivot.queue_free()
			
			return null
		
		return update_pivot_node(origin, parent, pivot)


static func update_area_node(origin: Node2D, parent: Node, area: STArea) -> STArea:
	if not is_instance_valid(area):
		for child: Node in parent.get_children():
			if child is STArea and (child as STArea).shaper == origin:
				area = child as STArea
				break
	
	if not is_instance_valid(area):
		area = STArea.new()
		area.shaper = origin
		add_generated_node(area, parent)
	
	return area


static func update_area_shape(
	area: STArea,
	enabled: bool,
	layer_value: int,
	mask_value: int,
	hull_points: PackedVector3Array,
	) -> void:
		if not is_instance_valid(area):
			return
		
		for child: Node in area.get_children():
			if child is CollisionShape3D:
				area.remove_child(child)
				child.queue_free()
		
		area.collision_layer = layer_value
		area.collision_mask = mask_value
		area.monitoring = enabled
		area.monitorable = enabled
		
		if not enabled or hull_points.size() < ShaperTech.MIN_POLYGON_POINTS:
			return
		
		var collision_shape: CollisionShape3D = CollisionShape3D.new()
		var convex_shape: ConvexPolygonShape3D = ConvexPolygonShape3D.new()
		
		convex_shape.points = hull_points
		collision_shape.shape = convex_shape
		add_generated_node(collision_shape, area)


static func update_rigid_body_node(
	origin: Node2D, parent: Node, body: STRigidBody3D
	) -> STRigidBody3D:
		if not is_instance_valid(body):
			for child: Node in parent.get_children():
				if child is STRigidBody3D and (child as STRigidBody3D).shaper == origin:
					body = child as STRigidBody3D
					break
		
		if not is_instance_valid(body):
			body = STRigidBody3D.new()
			body.shaper = origin
			add_generated_node(body, parent)
		
		return body


static func build_children(origin: Node, pivot_node: Node3D) -> void:
	for child: Node in origin.get_children():
		if child is STContainer:
			(child as STContainer).build()
			continue
		
		if child is STRigidContainer:
			(child as STRigidContainer).build()
			continue
		
		if child is STPolygon:
			if pivot_node != null:
				(child as STPolygon).pivot_external = pivot_node
			
			(child as STPolygon).build()
		
		elif child is STSlope:
			if pivot_node != null:
				(child as STSlope).pivot_external = pivot_node
			
			(child as STSlope).build()
		
		elif child is STWall:
			if pivot_node != null:
				(child as STWall).pivot_external = pivot_node
			
			(child as STWall).build()
		
		elif child is STFloor:
			if pivot_node != null:
				(child as STFloor).pivot_external = pivot_node
			
			(child as STFloor).build()
		
		elif child is STAnchor3D:
			(child as STAnchor3D).build()
		
		elif child is STMarker:
			(child as STMarker).build()
		
		elif child is STTrigger:
			if pivot_node != null:
				(child as STTrigger).pivot_external = pivot_node
			
			(child as STTrigger).build()
		
		elif child is STTerrain:
			if pivot_node != null:
				(child as STTerrain).pivot_external = pivot_node
			
			(child as STTerrain).build()
		
		build_children(child, pivot_node)
#endregion
