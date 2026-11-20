@tool
class_name STUtilsNodes extends RefCounted

#region Static Methods
static func add_generated_node(
	origin: Node,
	parent: Node,
	save_in_editor: bool,
	deferred: bool,
	) -> void:
		if deferred:
			add_generated_node.call_deferred(origin, parent, save_in_editor, false)
			return
		
		if (
			not is_instance_valid(origin) or not is_instance_valid(parent)
			or origin.is_queued_for_deletion() or parent.is_queued_for_deletion()
			):
				return
		
		parent.add_child(origin)
		
		if save_in_editor and Engine.is_editor_hint():
			origin.owner = parent.get_tree().edited_scene_root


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
	origin: MeshInstance3D,
	enabled: bool,
	layer_value: int,
	mask_value: int,
	save_in_editor: bool,
	deferred: bool,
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
		add_generated_collision_node(collision_body, collision_shape, origin, save_in_editor, deferred)


static func add_generated_collision_node(
	collision_body: StaticBody3D,
	collision_shape: CollisionShape3D,
	parent: Node,
	save_in_editor: bool,
	deferred: bool,
	) -> void:
		if deferred:
			add_generated_collision_node.call_deferred(
				collision_body, collision_shape, parent, save_in_editor, false
				)
			return
		
		if (
			not is_instance_valid(collision_body) or not is_instance_valid(parent)
			or collision_body.is_queued_for_deletion() or parent.is_queued_for_deletion()
			):
				return
		
		parent.add_child(collision_body)
		
		if save_in_editor and Engine.is_editor_hint():
			var scene_root: Node = parent.get_tree().edited_scene_root
			collision_body.owner = scene_root
			collision_shape.owner = scene_root


static func update_mesh_node(
	origin: Node2D,
	parent: Node,
	mesh: STMesh,
	save_in_editor: bool,
	deferred: bool,
	) -> STMesh:
		if not is_instance_valid(mesh):
			for child: Node in parent.get_children():
				if child is STMesh and (child as STMesh).shaper == origin:
					mesh = child as STMesh
					break
		
		if not is_instance_valid(mesh):
			mesh = STMesh.new()
			mesh.shaper = origin
			add_generated_node(mesh, parent, save_in_editor, deferred)
		
		else:
			mesh.mesh = null
		
		return mesh


static func update_timer_node(
	origin: Node2D,
	parent: Node,
	timer: STTimer,
	build_mode: ShaperTech.BuildMode,
	interval: float,
	save_in_editor: bool,
	deferred: bool,
	) -> STTimer:
		if not is_instance_valid(timer):
			for child: Node in parent.get_children():
				if (
					child is STTimer
					and (child as STTimer).shaper == origin
					and not child.is_queued_for_deletion()
					):
						timer = child as STTimer
						break
		
		var is_enabled: bool = (
			build_mode == ShaperTech.BuildMode.AUTOMATIC_ALWAYS
			or (
				build_mode == ShaperTech.BuildMode.AUTOMATIC_EDITOR_ONLY
				and Engine.is_editor_hint()
				)
			)
		
		if not is_enabled:
			if is_instance_valid(timer):
				timer.stop()
				timer.queue_free()
			
			return null
		
		if not is_instance_valid(timer):
			timer = STTimer.new()
			timer.shaper = origin
			timer.timeout.connect(Callable(origin, ShaperTech.METHOD_BUILD))
			add_generated_node(timer, parent, save_in_editor, deferred)
		
		timer.wait_time = maxf(ShaperTech.MIN_TIMER_INTERVAL, interval)
		
		if timer.is_inside_tree():
			timer.start()
		
		else:
			timer.start.call_deferred()
		
		return timer
#endregion
