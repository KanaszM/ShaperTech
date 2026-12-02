@icon("resources/icons/st_rigid_container.svg")
@tool
class_name STRigidContainer extends Node2D

#region Constants
const NAME: String = "STRigidContainer"
#endregion

#region Exports
@export_tool_button("Build", ShaperTech.ICON_TOOL_BUILD) var tool_call_build: Callable = build
@export var height_offset: float
@export var build_on_ready: bool = true
@export var data: STRigidContainerData: set = _set_data
#endregion

#region Private Variables
var _body: STRigidBody3D
#endregion

#region Public Methods
func build() -> void:
	_update_resources()
	
	var is_new_body: bool = not is_instance_valid(_body)
	
	_body = STUtilsNodes.update_rigid_body_node(self, self, _body)
	
	if is_new_body:
		_seed_body_transform()
	
	_update_body_properties()
	STUtilsNodes.build_children(self, _body)
	_harvest_collision_shapes()
	
	if not Engine.is_editor_hint():
		modulate = Color.TRANSPARENT


func get_body() -> RigidBody3D:
	return _body
#endregion

#region Private Methods
func _ready() -> void:
	_update_resources()
	
	if build_on_ready:
		build()


func _update_resources() -> void:
	if data == null:
		data = STRigidContainerData.new()


func _seed_body_transform() -> void:
	var origin: Vector2 = global_position + Vector2(
		data.geometry_position_offset.x, data.geometry_position_offset.z
		)
	var total_height_offset: float = (
		height_offset + STUtilsHierarchy.get_container_height_offset(self)
		)
	
	_body.position = Vector3(
		origin.x / data.geometry_scale,
		data.geometry_position_offset.y + total_height_offset,
		origin.y / data.geometry_scale,
		)
	_body.rotation.y = -(rotation + STUtilsHierarchy.get_container_rotation(self))


func _update_body_properties() -> void:
	_body.mass = data.body_mass
	_body.gravity_scale = data.body_gravity_scale
	_body.linear_damp = data.body_linear_damp
	_body.angular_damp = data.body_angular_damp
	_body.physics_material_override = data.body_physics_material_override
	_body.freeze = data.body_freeze
	_body.lock_rotation = data.body_lock_rotation
	_body.continuous_cd = data.body_continuous_cd
	_body.can_sleep = data.body_can_sleep
	_body.contact_monitor = data.body_contact_monitor
	_body.max_contacts_reported = data.body_max_contacts_reported
	_body.collision_layer = data.collision_layer
	_body.collision_mask = data.collision_mask


func _harvest_collision_shapes() -> void:
	for child: Node in _body.get_children():
		if child is CollisionShape3D:
			_body.remove_child(child)
			child.queue_free()
	
	var static_bodies: Array[StaticBody3D] = []
	
	_collect_static_bodies(_body, static_bodies)
	
	for static_body: StaticBody3D in static_bodies:
		for child: Node in static_body.get_children():
			if child is CollisionShape3D:
				var shape: CollisionShape3D = child as CollisionShape3D
				var shape_transform: Transform3D = (
					_body.global_transform.affine_inverse() * shape.global_transform
					)
				
				static_body.remove_child(shape)
				_body.add_child(shape)
				shape.transform = shape_transform
		
		static_body.get_parent().remove_child(static_body)
		static_body.queue_free()


func _collect_static_bodies(origin: Node, result: Array[StaticBody3D]) -> void:
	for child: Node in origin.get_children():
		if child is StaticBody3D:
			result.append(child as StaticBody3D)
		
		else:
			_collect_static_bodies(child, result)


func _set_data(arg: STRigidContainerData) -> void:
	data = STRigidContainerData.new() if arg == null else arg


func _to_string() -> String:
	return "%s(children: %d, height_offset: %.2f)" % [NAME, get_child_count(), height_offset]
#endregion
