@icon("../resources/icons/st_ico_wall.svg")
@tool
class_name STWall extends Line2D

#region Constants
const NAME: StringName = &"STWall"
#endregion

#region Exports
@export_tool_button("Build", ShaperTech.ICON_TOOL_BUILD) var tool_call_build: Callable = build
@export var data: STWallData: set = _set_data
@export var materials: STWallMaterials: set = _set_materials

@export_group("Parent", "parent_")
@export var parent_custom_node: Node
@export var parent_sync_position: bool = true

@export_group("Pivot", "pivot_")
@export var pivot_enabled: bool = false
@export var pivot_external: Node3D

@export_group("ID", "id_")
@export var id_index: int
#endregion

#region Private Variables
var _is_editor: bool

var _parent: Node
var _parent_origin: Vector2

var _mesh: STMesh
var _pivot: STPivot3D
var _array_mesh: ArrayMesh
var _surface_tool: SurfaceTool

var _points: PackedVector2Array
var _points_size: int
var _rotation_offset: float
#endregion

#region Public Methods
static func get_all_nodes() -> Array[STWall]:
	return Array(
		STUtilsNodes.get_nodes_in_group(NAME), TYPE_OBJECT, &"Line2D", STWall
		) as Array[STWall]


static func get_all_nodes_by_index(index: int) -> Array[STWall]:
	return get_all_nodes().filter(
		func(node: STWall) -> bool: return node.id_index == index
		)


func build() -> void:
	#region Reset
	_array_mesh = null
	_surface_tool = null
	
	_points.clear()
	
	_points_size = 0
	_rotation_offset = 0.0
	#endregion
	
	#region Updates
	_update_resources()
	_update_parent()
	_update_nodes()
	_update_geometry_and_tools()
	_update_front()
	_update_back()
	_update_mesh()
	_update_collision()
	#endregion


func get_calculated_points() -> PackedVector2Array:
	return _points


func get_collision() -> STStaticBody:
	return STUtilsNodes.get_collision(_mesh)


func get_collision_shape() -> CollisionShape3D:
	return STUtilsNodes.get_collision_shape(_mesh)


func get_pivot() -> Node3D:
	return pivot_external if pivot_external != null else _pivot
#endregion

#region Private Methods
func _notification(what: int) -> void:
	if _mesh == null or data == null:
		return
	
	match what:
		NOTIFICATION_VISIBILITY_CHANGED when data.geometry_sync_visibility:
			_mesh.visible = is_visible_in_tree()


func _ready() -> void:
	add_to_group(NAME)
	_is_editor = Engine.is_editor_hint()
	_update_resources()


func _update_resources() -> void:
	if data == null:
		data = STWallData.new()
	
	if materials == null:
		materials = STWallMaterials.new()


func _update_parent() -> void:
	_parent = self if parent_custom_node == null else parent_custom_node
	_parent_origin = STUtilsHierarchy.get_parent_origin(
		self, _parent, parent_sync_position, data.geometry_scale
		)


func _update_nodes() -> void:
	_pivot = STUtilsNodes.update_pivot_parent(self, _parent, pivot_enabled, pivot_external, _pivot)
	_mesh = STUtilsNodes.update_mesh_node(
		self, get_pivot() if get_pivot() != null else _parent, _mesh
		)


func _update_geometry_and_tools() -> void:
	_points_size = points.size()
	
	if _points_size < STWallData.MIN_POINTS:
		return
	
	if data.geometry_scale <= 0.0:
		push_error(ShaperTech.ERROR_GEOMETRY_SCALE_MUST_BE_POSITIVE % NAME)
		return
	
	var rotation_transform: Transform2D = Transform2D(
		deg_to_rad(data.geometry_rotation + _rotation_offset)
		+ STUtilsHierarchy.get_container_rotation(self),
		Vector2.ZERO
		)
	var origin: Vector2 = _parent_origin + Vector2(
		data.geometry_position_offset.x, data.geometry_position_offset.z
		)
	
	for point: Vector2 in points:
		_points.append(origin + rotation_transform * point)
	
	_array_mesh = ArrayMesh.new()
	_surface_tool = SurfaceTool.new()


func _update_front() -> void:
	if _points.is_empty() or _surface_tool == null:
		return
	
	var front_material: Material = materials.get_front_material()

	if front_material == null:
		return

	var front_rotation: float = materials.get_front_rotation()
	var front_reverse_faces_mode: ShaperTech.MaterialReverseFacesMode = (
		materials.get_front_reverse_faces_mode()
		)
	var front_reverse_faces: bool = STUtilsMaterials.get_reverse_faces(front_reverse_faces_mode)
	var front_tile_horizontal: bool = materials.get_front_tile_horizontal()
	var front_tile_vertical: bool = materials.get_front_tile_vertical()
	var front_texture_direction: Vector2 = materials.get_front_texture_direction()
	var front_modulate: Color = (
		materials.get_front_modulate() * STUtilsHierarchy.get_container_modulate(self)
		)
	var accumulated_length: float = 0.0
	
	_surface_tool.clear()
	_surface_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_surface_tool.set_material(
		STUtilsMaterials.get_modulated_material(front_material, front_modulate)
		)
	
	for point_idx: int in range(_points_size - 1):
		var point_0: Vector2 = _points[point_idx] / data.geometry_scale
		var point_1: Vector2 = _points[point_idx + 1] / data.geometry_scale
		
		var segment_length: float = point_1.distance_to(point_0)
		
		var bottom_0: Vector3 = _get_bottom_vertex(point_0)
		var bottom_1: Vector3 = _get_bottom_vertex(point_1)
		var top_0: Vector3 = _get_top_vertex(point_1, true)
		var top_1: Vector3 = _get_top_vertex(point_0, false)
		
		var left_height: float = bottom_0.distance_to(top_1)
		var right_height: float = bottom_1.distance_to(top_0)
		
		var uv_0: Vector2 = STUtilsMaterials.get_rotated_uv(
			Vector2(accumulated_length, left_height),
			Vector2(accumulated_length, 0.0),
			segment_length,
			left_height,
			front_tile_horizontal,
			front_tile_vertical,
			front_texture_direction,
			front_rotation
			)
		var uv_1: Vector2 = STUtilsMaterials.get_rotated_uv(
			Vector2(accumulated_length + segment_length, right_height),
			Vector2(accumulated_length, 0.0),
			segment_length,
			right_height,
			front_tile_horizontal,
			front_tile_vertical,
			front_texture_direction,
			front_rotation
			)
		var uv_2: Vector2 = STUtilsMaterials.get_rotated_uv(
			Vector2(accumulated_length + segment_length, 0.0),
			Vector2(accumulated_length, 0.0),
			segment_length,
			right_height,
			front_tile_horizontal,
			front_tile_vertical,
			front_texture_direction,
			front_rotation
			)
		var uv_3: Vector2 = STUtilsMaterials.get_rotated_uv(
			Vector2(accumulated_length, 0.0),
			Vector2(accumulated_length, 0.0),
			segment_length,
			left_height,
			front_tile_horizontal,
			front_tile_vertical,
			front_texture_direction,
			front_rotation
			)
		
		STUtilsMesh.add_triangle(
			_surface_tool,
			uv_0, bottom_0,
			uv_1, bottom_1,
			uv_2, top_0,
			front_reverse_faces,
			front_modulate
			)
		STUtilsMesh.add_triangle(
			_surface_tool,
			uv_0, bottom_0,
			uv_2, top_0,
			uv_3, top_1,
			front_reverse_faces,
			front_modulate
			)
		accumulated_length += segment_length
	
	STUtilsMesh.finish_surface(_surface_tool, _array_mesh)


func _update_back() -> void:
	if _points.is_empty() or _surface_tool == null:
		return
	
	var back_material: Material = materials.get_back_material()
	
	if back_material == null:
		return
	
	var back_rotation: float = materials.get_back_rotation()
	var back_reverse_faces_mode: ShaperTech.MaterialReverseFacesMode = (
		materials.get_back_reverse_faces_mode()
		)
	var back_reverse_faces: bool = STUtilsMaterials.get_reverse_faces(back_reverse_faces_mode)
	var back_tile_horizontal: bool = materials.get_back_tile_horizontal()
	var back_tile_vertical: bool = materials.get_back_tile_vertical()
	var back_texture_direction: Vector2 = materials.get_back_texture_direction()
	var back_modulate: Color = (
		materials.get_back_modulate() * STUtilsHierarchy.get_container_modulate(self)
		)
	var accumulated_length: float = 0.0
	
	_surface_tool.clear()
	_surface_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_surface_tool.set_material(
		STUtilsMaterials.get_modulated_material(back_material, back_modulate)
		)
	
	for point_idx: int in range(_points_size - 1):
		var point_0: Vector2 = _points[point_idx] / data.geometry_scale
		var point_1: Vector2 = _points[point_idx + 1] / data.geometry_scale
		
		var segment_length: float = point_1.distance_to(point_0)
		
		var bottom_0: Vector3 = _get_bottom_vertex(point_0)
		var bottom_1: Vector3 = _get_bottom_vertex(point_1)
		
		var top_0: Vector3 = _get_top_vertex(point_1, true)
		var top_1: Vector3 = _get_top_vertex(point_0, false)
		
		var left_height: float = bottom_0.distance_to(top_1)
		var right_height: float = bottom_1.distance_to(top_0)
		
		var uv_0: Vector2 = STUtilsMaterials.get_rotated_uv(
			Vector2(accumulated_length, left_height),
			Vector2(accumulated_length, 0.0),
			segment_length,
			left_height,
			back_tile_horizontal,
			back_tile_vertical,
			back_texture_direction,
			back_rotation
			)
		var uv_1: Vector2 = STUtilsMaterials.get_rotated_uv(
			Vector2(accumulated_length + segment_length, right_height),
			Vector2(accumulated_length, 0.0),
			segment_length,
			right_height,
			back_tile_horizontal,
			back_tile_vertical,
			back_texture_direction,
			back_rotation
			)
		var uv_2: Vector2 = STUtilsMaterials.get_rotated_uv(
			Vector2(accumulated_length + segment_length, 0.0),
			Vector2(accumulated_length, 0.0),
			segment_length,
			right_height,
			back_tile_horizontal,
			back_tile_vertical,
			back_texture_direction,
			back_rotation
			)
		var uv_3: Vector2 = STUtilsMaterials.get_rotated_uv(
			Vector2(accumulated_length, 0.0),
			Vector2(accumulated_length, 0.0),
			segment_length,
			left_height,
			back_tile_horizontal,
			back_tile_vertical,
			back_texture_direction,
			back_rotation
			)
		
		STUtilsMesh.add_triangle(
			_surface_tool,
			uv_3, top_1,
			uv_2, top_0,
			uv_1, bottom_1,
			back_reverse_faces,
			back_modulate
			)
		STUtilsMesh.add_triangle(
			_surface_tool,
			uv_3, top_1,
			uv_1, bottom_1,
			uv_0, bottom_0,
			back_reverse_faces,
			back_modulate
			)
		accumulated_length += segment_length
	
	STUtilsMesh.finish_surface(_surface_tool, _array_mesh)


func _get_bottom_vertex(point: Vector2) -> Vector3:
	return Vector3(
		point.x,
		data.geometry_skew_y if data.geometry_skew_y_reversed else 0.0,
		point.y + data.geometry_skew_z if data.geometry_skew_z_reversed else point.y
		)


func _get_top_vertex(point: Vector2, at_segment_end: bool) -> Vector3:
	var top_height: float = data.geometry_height
	var depth: float = point.y
	
	if data.geometry_skew_y_reversed != at_segment_end:
		top_height += data.geometry_skew_y
	
	if not data.geometry_skew_z_reversed:
		depth -= data.geometry_skew_z
	
	return Vector3(point.x, top_height, depth)


func _update_mesh() -> void:
	if _mesh == null:
		return
	
	_mesh.mesh = _array_mesh
	_mesh.position.y = (
		data.geometry_distance
		+ data.geometry_position_offset.y
		+ STUtilsHierarchy.get_mesh_height_offset(self, _parent)
		)
	_mesh.visible = is_visible_in_tree() if data.geometry_sync_visibility else true


func _update_collision() -> void:
	STUtilsNodes.update_collision(
		_mesh,
		data.collision_enabled and (not _is_editor or data.collision_enabled_in_editor),
		data.collision_layer,
		data.collision_mask,
		materials.surface_profile,
		)


func _set_data(arg: STWallData) -> void:
	data = STWallData.new() if arg == null else arg


func _set_materials(arg: STWallMaterials) -> void:
	materials = STWallMaterials.new() if arg == null else arg


func _to_string() -> String:
	return "%s(points: %d, height: %.2f, scale: %.2f)" % [
		NAME,
		_points_size,
		data.geometry_height if data != null else 0.0,
		data.geometry_scale if data != null else ShaperTech.DEFAULT_GEOMETRY_SCALE,
		]
#endregion
