@icon("../resources/icons/st_ico_trigger.svg")
@tool
class_name STTrigger extends Polygon2D

#region Constants
const NAME: StringName = &"STTrigger"
#endregion

#region Exports
@export_tool_button("Build", ShaperTech.ICON_TOOL_BUILD) var tool_call_build: Callable = build
@export var data: STTriggerData: set = _set_data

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

#region Public Variables
var callback_body_entered: Callable
var callback_body_exited: Callable

var callback_area_entered: Callable
var callback_area_exited: Callable
#endregion

#region Private Variables
var _is_editor: bool

var _parent: Node
var _parent_origin: Vector2

var _area: STArea
var _pivot: STPivot3D
var _indicator: MeshInstance3D
var _hull_points: PackedVector3Array

var _points_size: int
var _rotation_offset: float
var _rotation_transform: Transform2D
#endregion

#region Public Methods
static func get_all_nodes() -> Array[STTrigger]:
	return Array(
		STUtilsNodes.get_nodes_in_group(NAME), TYPE_OBJECT, &"Polygon2D", STTrigger
		) as Array[STTrigger]


static func get_all_nodes_by_index(index: int) -> Array[STTrigger]:
	return get_all_nodes().filter(
		func(node: STTrigger) -> bool: return node.id_index == index
		)


func build() -> void:
	#region Reset
	_hull_points.clear()
	
	_points_size = 0
	_rotation_offset = 0.0
	_rotation_transform = Transform2D.IDENTITY
	#endregion
	
	#region Updates
	_update_resources()
	_update_parent()
	_update_nodes()
	_update_geometry_and_tools()
	_update_indicator()
	_update_area()
	_update_collision()
	_update_callbacks()
	#endregion


func get_random_point() -> Vector2:
	return STUtilsPolygon.get_random_polygon_point(polygon)


func get_area() -> Area3D:
	return _area


func get_pivot() -> Node3D:
	return pivot_external if pivot_external != null else _pivot
#endregion

#region Private Methods
func _notification(what: int) -> void:
	if _indicator == null or data == null:
		return
	
	match what:
		NOTIFICATION_VISIBILITY_CHANGED:
			_indicator.visible = is_visible_in_tree()


func _ready() -> void:
	add_to_group(NAME)
	_is_editor = Engine.is_editor_hint()
	_update_resources()


func _update_resources() -> void:
	if data == null:
		data = STTriggerData.new()


func _update_parent() -> void:
	_parent = self if parent_custom_node == null else parent_custom_node
	_parent_origin = STUtilsHierarchy.get_parent_origin(
		self, _parent, parent_sync_position, data.geometry_scale
		)


func _update_nodes() -> void:
	_pivot = STUtilsNodes.update_pivot_parent(self, _parent, pivot_enabled, pivot_external, _pivot)
	_area = STUtilsNodes.update_area_node(
		self, get_pivot() if get_pivot() != null else _parent, _area
		)


func _update_geometry_and_tools() -> void:
	_points_size = polygon.size()
	
	if _points_size < ShaperTech.MIN_POLYGON_POINTS:
		return
	
	if data.geometry_scale <= 0.0:
		push_error(ShaperTech.ERROR_GEOMETRY_SCALE_MUST_BE_POSITIVE % NAME)
		return
	
	_rotation_transform = Transform2D(
		deg_to_rad(data.geometry_rotation + _rotation_offset)
		+ STUtilsHierarchy.get_container_rotation(self),
		Vector2.ZERO
		)
	
	var origin: Vector2 = _parent_origin + Vector2(
		data.geometry_position_offset.x, data.geometry_position_offset.z
		)
	
	for point: Vector2 in polygon:
		var local_point: Vector2 = (origin + _rotation_transform * point) / data.geometry_scale
		
		_hull_points.append(Vector3(local_point.x, 0.0, local_point.y))
		_hull_points.append(Vector3(local_point.x, data.geometry_height, local_point.y))


func _update_indicator() -> void:
	if not _is_editor:
		return
	
	if not is_instance_valid(_indicator):
		_indicator = MeshInstance3D.new()
		STUtilsNodes.add_generated_node(_indicator, _area)
	
	_indicator.mesh = _get_indicator_mesh() if not _hull_points.is_empty() else null


func _get_indicator_mesh() -> ArrayMesh:
	var array_mesh: ArrayMesh = ArrayMesh.new()
	var surface_tool: SurfaceTool = SurfaceTool.new()
	var cap_indices: PackedInt32Array = Geometry2D.triangulate_polygon(polygon)
	
	surface_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface_tool.set_material(_get_indicator_material())
	
	for point_index: int in _points_size:
		var next_index: int = (point_index + 1) % _points_size
		var bottom_a: Vector3 = _hull_points[point_index * 2]
		var top_a: Vector3 = _hull_points[point_index * 2 + 1]
		var bottom_b: Vector3 = _hull_points[next_index * 2]
		var top_b: Vector3 = _hull_points[next_index * 2 + 1]
		
		surface_tool.add_vertex(bottom_a)
		surface_tool.add_vertex(bottom_b)
		surface_tool.add_vertex(top_b)
		surface_tool.add_vertex(bottom_a)
		surface_tool.add_vertex(top_b)
		surface_tool.add_vertex(top_a)
	
	if not cap_indices.is_empty() and cap_indices.size() % ShaperTech.COUNT_TRIANGLE_INDEX == 0:
		for cap_point_index: int in range(0, cap_indices.size(), ShaperTech.COUNT_TRIANGLE_INDEX):
			var i0: int = cap_indices[cap_point_index]
			var i1: int = cap_indices[cap_point_index + 1]
			var i2: int = cap_indices[cap_point_index + 2]
			
			surface_tool.add_vertex(_hull_points[i0 * 2])
			surface_tool.add_vertex(_hull_points[i1 * 2])
			surface_tool.add_vertex(_hull_points[i2 * 2])
			surface_tool.add_vertex(_hull_points[i0 * 2 + 1])
			surface_tool.add_vertex(_hull_points[i1 * 2 + 1])
			surface_tool.add_vertex(_hull_points[i2 * 2 + 1])
	
	surface_tool.commit(array_mesh)
	
	return array_mesh


func _get_indicator_material() -> StandardMaterial3D:
	var indicator_material: StandardMaterial3D = StandardMaterial3D.new()
	
	indicator_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	indicator_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	indicator_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	indicator_material.albedo_color = STTriggerData.INDICATOR_COLOR
	
	return indicator_material


func _update_area() -> void:
	_area.position.y = (
		data.geometry_distance
		+ data.geometry_position_offset.y
		+ STUtilsHierarchy.get_mesh_height_offset(self, _parent)
		)


func _update_collision() -> void:
	STUtilsNodes.update_area_shape(
		_area,
		data.collision_enabled and (not _is_editor or data.collision_enabled_in_editor),
		data.collision_layer,
		data.collision_mask,
		_hull_points,
		)


func _update_callbacks() -> void:
	if callback_body_entered.is_valid():
		if not _area.body_entered.is_connected(callback_body_entered):
			_area.body_entered.connect(callback_body_entered)
	
	if callback_body_exited.is_valid():
		if not _area.body_exited.is_connected(callback_body_exited):
			_area.body_exited.connect(callback_body_exited)
	
	if callback_area_entered.is_valid():
		if not _area.area_entered.is_connected(callback_area_entered):
			_area.area_entered.connect(callback_area_entered)
	
	if callback_area_exited.is_valid():
		if not _area.area_exited.is_connected(callback_area_exited):
			_area.area_exited.connect(callback_area_exited)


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


func _set_data(arg: STTriggerData) -> void:
	data = STTriggerData.new() if arg == null else arg


func _to_string() -> String:
	return "%s(points: %d, distance: %.2f, scale: %.2f)" % [
		NAME,
		_points_size,
		data.geometry_distance if data != null else 0.0,
		data.geometry_scale if data != null else ShaperTech.DEFAULT_GEOMETRY_SCALE,
		]
#endregion
