@tool
class_name STUtilsNodes extends RefCounted

#region Static Methods
static func get_tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


static func get_nodes_in_group(group: StringName) -> Array[Node]:
	return get_tree().get_nodes_in_group(group)


static func add_generated_node(origin: Node, parent: Node) -> void:
	if (
		not is_instance_valid(origin) or not is_instance_valid(parent)
		or origin.is_queued_for_deletion() or parent.is_queued_for_deletion()
		):
			return
	
	parent.add_child(origin)


static func get_collision(origin: MeshInstance3D) -> STStaticBody:
	if not is_instance_valid(origin):
		return null
	
	for child: Node in origin.get_children():
		if child is STStaticBody:
			return child as STStaticBody
	
	return null


static func get_collision_shape(origin: MeshInstance3D) -> CollisionShape3D:
	var collision_body: STStaticBody = get_collision(origin)
	
	if not is_instance_valid(collision_body):
		return null
	
	for child: Node in collision_body.get_children():
		if child is CollisionShape3D:
			return child as CollisionShape3D
	
	return null


static func update_collision(
	origin: MeshInstance3D,
	enabled: bool,
	layer_value: int,
	mask_value: int,
	surface_profile: STSurfaceProfile = null,
	) -> void:
		if not is_instance_valid(origin):
			return
		
		for child: Node in origin.get_children():
			if child is STStaticBody:
				origin.remove_child(child)
				child.queue_free()
		
		if not enabled or origin.mesh == null or origin.mesh.get_surface_count() == 0:
			return
		
		var collision_body: STStaticBody = STStaticBody.new()
		var collision_shape: CollisionShape3D = CollisionShape3D.new()
		
		collision_shape.shape = origin.mesh.create_trimesh_shape()
		collision_body.origin = origin
		collision_body.surface_profile = surface_profile
		collision_body.add_child(collision_shape)
		
		add_generated_collision_node(collision_body, origin)
		
		for child: Node in origin.get_children():
			if child is STStaticBody:
				var body := child as STStaticBody
				
				body.collision_layer = layer_value
				body.collision_mask = mask_value


static func add_generated_collision_node(collision_body: STStaticBody, parent: Node) -> void:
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
		
		area._collision_shape = collision_shape
		area._convex_shape = convex_shape
		
		convex_shape.points = hull_points
		collision_shape.shape = convex_shape
		
		add_generated_node(collision_shape, area)


static func build_children(
	origin: Node,
	pivot_shared_node: Node3D,
	parent_custom_node: Node,
	parent_sync_position: bool = true
	) -> void:
		var is_editor: bool = Engine.is_editor_hint()
		var func_hide_shaper: Callable = func(shaper: CanvasItem) -> void:
			if not is_editor:
				shaper.self_modulate = Color.TRANSPARENT
		
		for child: Node in origin.get_children():
			if child is STCable:
				var shaper := child as STCable
				
				if pivot_shared_node != null:
					shaper.pivot_external = pivot_shared_node
				
				if parent_custom_node != null:
					shaper.parent_custom_node = parent_custom_node
					shaper.parent_sync_position = parent_sync_position
				
				func_hide_shaper.call(shaper)
				shaper.build()
			
			elif child is STAnchor3D:
				var shaper := child as STAnchor3D
				
				shaper.build()
				continue
			
			elif child is STContainer:
				var shaper := child as STContainer
				
				func_hide_shaper.call(shaper)
				shaper.build()
				continue
			
			elif child is STMarker:
				var shaper := child as STMarker
				
				func_hide_shaper.call(shaper)
				shaper.build()
			
			elif child is STPivot3D:
				var shaper := child as STPivot3D
				
				shaper.build()
			
			elif child is STFloor:
				var shaper := child as STFloor
				
				if pivot_shared_node != null:
					shaper.pivot_external = pivot_shared_node
				
				if parent_custom_node != null:
					shaper.parent_custom_node = parent_custom_node
					shaper.parent_sync_position = parent_sync_position
				
				func_hide_shaper.call(shaper)
				shaper.build()
			
			if child is STPolygon:
				var shaper := child as STPolygon
				
				if pivot_shared_node != null:
					shaper.pivot_external = pivot_shared_node
				
				if parent_custom_node != null:
					shaper.parent_custom_node = parent_custom_node
					shaper.parent_sync_position = parent_sync_position
				
				func_hide_shaper.call(shaper)
				shaper.build()
			
			elif child is STSlope:
				var shaper := child as STSlope
				
				if pivot_shared_node != null:
					shaper.pivot_external = pivot_shared_node
				
				if parent_custom_node != null:
					shaper.parent_custom_node = parent_custom_node
					shaper.parent_sync_position = parent_sync_position
				
				func_hide_shaper.call(shaper)
				shaper.build()
			
			elif child is STTerrain:
				var shaper := child as STTerrain
				
				if pivot_shared_node != null:
					shaper.pivot_external = pivot_shared_node
				
				if parent_custom_node != null:
					shaper.parent_custom_node = parent_custom_node
					shaper.parent_sync_position = parent_sync_position
				
				func_hide_shaper.call(shaper)
				shaper.build()
			
			elif child is STTrigger:
				var shaper := child as STTrigger
				
				if pivot_shared_node != null:
					shaper.pivot_external = pivot_shared_node
				
				if parent_custom_node != null:
					shaper.parent_custom_node = parent_custom_node
					shaper.parent_sync_position = parent_sync_position
				
				func_hide_shaper.call(shaper)
				shaper.build()
			
			elif child is STClutter:
				var shaper := child as STClutter
				
				if pivot_shared_node != null:
					shaper.pivot_external = pivot_shared_node
				
				if parent_custom_node != null:
					shaper.parent_custom_node = parent_custom_node
					shaper.parent_sync_position = parent_sync_position
				
				func_hide_shaper.call(shaper)
				shaper.build()
			
			elif child is STWall:
				var shaper := child as STWall
				
				if pivot_shared_node != null:
					shaper.pivot_external = pivot_shared_node
				
				if parent_custom_node != null:
					shaper.parent_custom_node = parent_custom_node
					shaper.parent_sync_position = parent_sync_position
				
				func_hide_shaper.call(shaper)
				shaper.build()
			
			build_children(child, pivot_shared_node, parent_custom_node, parent_sync_position)
#endregion
