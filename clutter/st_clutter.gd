@icon("../resources/icons/st_ico_clutter.svg")
@tool
class_name STClutter extends Polygon2D

#region Constants
const NAME: StringName = &"STClutter"
#endregion

#region Exports
@export_tool_button("Build", ShaperTech.ICON_TOOL_BUILD) var tool_call_build: Callable = build
@export var data: STClutterData: set = _set_data

@export_group("Parent", "parent_")
@export var parent_custom_node: Node
@export var parent_sync_position: bool = true

@export_group("Pivot", "pivot_")
@export var pivot_enabled: bool = false
@export var pivot_external: Node3D

@export_group("Tools", "tool_")
@export_subgroup("Offset", "tool_offset_")
@export var tool_offset_delta: float
@export_tool_button(
	"Expand", ShaperTech.ICON_TOOL_OFFSET_EXPAND
	) var tool_offset_expand: Callable = _execute_tool_offset.bind(true)
@export_tool_button(
	"Shrink", ShaperTech.ICON_TOOL_OFFSET_SHRINK
	) var tool_offset_shrink: Callable = _execute_tool_offset.bind(false)

@export_subgroup("Flip", "tool_flip_")
@export_tool_button(
	"Horizontally", ShaperTech.ICON_TOOL_FLIP_HORIZONTAL
	) var tool_flip_h: Callable = _execute_tool_flip.bind(true)
@export_tool_button(
	"Vertically", ShaperTech.ICON_TOOL_FLIP_VERTICAL
	) var tool_flip_v: Callable = _execute_tool_flip.bind(false)

@export_group("Preset", "preset_")
@export_tool_button(
	"Apply", ShaperTech.ICON_TOOL_PRESET_APPLY
	) var preset_tool_call_apply: Callable = _apply_preset
@export var preset_type: ShaperTech.PresetType
@export var preset_center_point: Vector2

@export_subgroup("Preset/Circle Properties", "preset_circle_")
@export var preset_circle_radius: float
@export var preset_circle_angle_to: float = TAU
@export var preset_circle_angle_from: float
@export_range(
	ShaperTech.MIN_POLYGON_POINTS, ShaperTech.MAX_PRESET_DETAIL, 1
	) var preset_circle_detail: int

@export_subgroup("Preset/Rectangle Properties", "preset_rectangle_")
@export var preset_rectangle_size: Vector2
@export var preset_rectangle_corner_radius: float
@export var preset_rectangle_corner_segments: int

@export_subgroup("Preset/Torus Properties", "preset_torus_")
@export var preset_torus_radius: float
@export var preset_torus_thickness: float
@export_range(
	ShaperTech.MIN_POLYGON_POINTS, ShaperTech.MAX_PRESET_DETAIL, 1
	) var preset_torus_detail: int

@export_subgroup("Preset/Blob Properties", "preset_blob_")
@export var preset_blob_radius: float
@export var preset_blob_radius_variance: float
@export_range(
	ShaperTech.MIN_POLYGON_POINTS, ShaperTech.MAX_PRESET_DETAIL, 1
	) var preset_blob_detail: int
@export var preset_blob_noise_frequency: float = 1.0
@export var preset_blob_seed: int

@export_group("ID", "id_")
@export var id_index: int
#endregion

#region Private Variables
var _parent: Node
var _parent_origin: Vector2

var _pivot: STPivot3D

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _points_size: int
var _rotation_offset: float
var _rotation_transform: Transform2D

var _instances: Array[Node3D]
#endregion

#region Public Methods
static func get_all_nodes() -> Array[STClutter]:
	return Array(
		STUtilsNodes.get_nodes_in_group(NAME), TYPE_OBJECT, &"Polygon2D", STClutter
		) as Array[STClutter]


static func get_all_nodes_by_index(index: int) -> Array[STClutter]:
	return get_all_nodes().filter(
		func(node: STClutter) -> bool: return node.id_index == index
		)


func build() -> void:
	#region Reset
	_clear_instances()
	
	_points_size = 0
	_rotation_offset = 0.0
	_rotation_transform = Transform2D.IDENTITY
	#endregion
	
	#region Updates
	_update_resources()
	_update_parent()
	_update_nodes()
	_update_geometry()
	_update_fill()
	#endregion


func get_random_point() -> Vector2:
	return STUtilsPolygon.get_random_polygon_point(polygon)


func get_instances() -> Array[Node3D]:
	return _instances


func get_pivot() -> Node3D:
	return pivot_external if pivot_external != null else _pivot
#endregion

#region Private Methods
func _ready() -> void:
	add_to_group(NAME)
	_update_resources()


func _update_resources() -> void:
	if data == null:
		data = STClutterData.new()


func _update_parent() -> void:
	_parent = self if parent_custom_node == null else parent_custom_node
	_parent_origin = STUtilsHierarchy.get_parent_origin(
		self, _parent, parent_sync_position, data.geometry_scale
		)


func _update_nodes() -> void:
	_pivot = STUtilsNodes.update_pivot_parent(self, _parent, pivot_enabled, pivot_external, _pivot)


func _update_geometry() -> void:
	_points_size = polygon.size()
	
	if _points_size < ShaperTech.MIN_POLYGON_POINTS:
		return
	
	_rotation_transform = Transform2D(
		deg_to_rad(data.geometry_rotation + _rotation_offset)
		+ STUtilsHierarchy.get_container_rotation(self),
		Vector2.ZERO
		)


func _update_fill() -> void:
	if _points_size < ShaperTech.MIN_POLYGON_POINTS:
		return
	
	if data.geometry_scale <= 0.0:
		push_error(ShaperTech.ERROR_GEOMETRY_SCALE_MUST_BE_POSITIVE % NAME)
		return
	
	var available_packs := data.fill_packs.filter(
		func(pack: PackedScene) -> bool: return pack != null
		) as Array[PackedScene]
	
	if available_packs.is_empty():
		return
	
	var sample_polygon: PackedVector2Array = (
		STUtilsPolygon.get_offsetted_polygon(polygon, false, data.fill_margin)
		if data.fill_margin > 0.0
		else polygon
		)
	
	if sample_polygon.size() < ShaperTech.MIN_POLYGON_POINTS:
		return
	
	var target_parent: Node = get_pivot() if get_pivot() != null else _parent
	var min_count: int = mini(data.fill_min_count, data.fill_max_count)
	var max_count: int = maxi(data.fill_min_count, data.fill_max_count)
	var origin: Vector2 = _parent_origin + Vector2(
		data.geometry_position_offset.x, data.geometry_position_offset.z
		)
	var reference_height: float = (
		data.geometry_distance
		+ data.geometry_position_offset.y
		+ STUtilsHierarchy.get_mesh_height_offset(self, _parent)
		)
	
	_rng.seed = data.fill_seed
	
	var total_count: int = _rng.randi_range(min_count, max_count)
	
	for index: int in total_count:
		var pack: PackedScene = available_packs[_rng.randi() % available_packs.size()]
		var instance: Node = pack.instantiate()
		
		if not instance is Node3D:
			instance.queue_free()
			continue
		
		var point: Vector2 = STUtilsPolygon.get_random_polygon_point(sample_polygon, _rng)
		var local_point: Vector2 = (origin + _rotation_transform * point) / data.geometry_scale
		var instance_3d := instance as Node3D
		
		STUtilsNodes.add_generated_node(instance_3d, target_parent)
		instance_3d.position = Vector3(local_point.x, reference_height, local_point.y)
		_instances.append(instance_3d)
		
		if data.snap_mode != STClutterData.SnapMode.DISABLED:
			_apply_snap(instance_3d)


func _apply_snap(instance: Node3D) -> void:
	var direction: Vector3 = Vector3.DOWN
	
	match data.snap_mode:
		STClutterData.SnapMode.TOP:
			direction = Vector3.UP
		
		STClutterData.SnapMode.BOTH:
			direction = (
				Vector3.UP if _rng.randf() < data.snap_randomness_chance else Vector3.DOWN
				)
	
	var ray_origin: Vector3 = instance.global_position
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		ray_origin,
		ray_origin + direction * data.snap_max_detection_range,
		data.snap_collision_mask
		)
	var result: Dictionary = instance.get_world_3d().direct_space_state.intersect_ray(query)
	
	if result.is_empty():
		return
	
	instance.global_position = result.position
	
	if data.snap_align_to_normal:
		instance.basis = _get_aligned_basis(instance.basis, result.normal)


func _get_aligned_basis(current_basis: Basis, normal: Vector3) -> Basis:
	var forward: Vector3 = -current_basis.z
	var right: Vector3 = forward.cross(normal)
	
	if right.is_zero_approx():
		right = current_basis.x
	
	right = right.normalized()
	forward = normal.cross(right).normalized()
	
	return Basis(right, normal, -forward).orthonormalized()


func _clear_instances() -> void:
	for instance: Node3D in _instances:
		if is_instance_valid(instance):
			instance.get_parent().remove_child(instance)
			instance.queue_free()
	
	_instances.clear()


func _execute_tool_offset(mode: bool) -> void:
	polygon = STUtilsPolygon.get_offsetted_polygon(polygon, mode, tool_offset_delta)
	build()


func _execute_tool_flip(mode: bool) -> void:
	polygon = STUtilsPolygon.get_flipped_polygon(polygon, mode)
	build()


func _apply_preset() -> void:
	var points: PackedVector2Array
	
	match preset_type:
		ShaperTech.PresetType.CIRCLE:
			points = STUtilsPresets.get_circle_points(
				preset_center_point,
				preset_circle_radius,
				preset_circle_angle_to,
				preset_circle_angle_from,
				preset_circle_detail
				)
		
		ShaperTech.PresetType.RECTANGLE:
			points = STUtilsPresets.get_rectangle_points(
				preset_center_point,
				preset_rectangle_size,
				preset_rectangle_corner_radius,
				preset_rectangle_corner_segments
				)
		
		ShaperTech.PresetType.TORUS:
			points = STUtilsPresets.get_torus_points(
				preset_center_point,
				preset_torus_radius,
				preset_torus_thickness,
				preset_torus_detail
				)
		
		ShaperTech.PresetType.BLOB:
			points = STUtilsPresets.get_blob_points(
				preset_center_point,
				preset_blob_radius,
				preset_blob_radius_variance,
				preset_blob_detail,
				preset_blob_noise_frequency,
				preset_blob_seed
				)
	
	if points.size() >= ShaperTech.MIN_POLYGON_POINTS:
		polygon = points
	
	build()


func _set_data(arg: STClutterData) -> void:
	data = STClutterData.new() if arg == null else arg


func _to_string() -> String:
	return "%s(points: %d, distance: %.2f, scale: %.2f)" % [
		NAME,
		_points_size,
		data.geometry_distance if data != null else 0.0,
		data.geometry_scale if data != null else ShaperTech.DEFAULT_GEOMETRY_SCALE,
		]
#endregion
