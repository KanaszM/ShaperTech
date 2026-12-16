@icon("../resources/icons/st_ico_polygon.svg")
@tool
class_name STPolygon extends Polygon2D

#region Constants
const NAME: StringName = &"STPolygon"
#endregion

#region Exports
@export_tool_button("Build", ShaperTech.ICON_TOOL_BUILD) var tool_call_build: Callable = build
@export var data: STPolygonData: set = _set_data
@export var materials: STPolygonMaterials: set = _set_materials

@export_group("Parent", "parent_")
@export var parent_custom_node: Node
@export var parent_sync_position: bool = true

@export_group("Pivot", "pivot_")
@export var pivot_enabled: bool = false
@export var pivot_external: Node3D

@export_group("Tools", "tool_")
@export_subgroup("Offset", "tool_offset_")
@export var tool_offset_delta: float
@export var tool_offset_target_top: bool
@export var tool_offset_target_bottom: bool
@export var tool_offset_ring_points_top: PackedVector2Array
@export var tool_offset_ring_points_bottom: PackedVector2Array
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

@export_subgroup("Jitter", "tool_jitter_")
@export var tool_jitter_min: float
@export var tool_jitter_max: float
@export var tool_jitter_seed: int
@export var tool_jitter_target_top: bool
@export var tool_jitter_target_bottom: bool
@export_tool_button(
	"Apply", ShaperTech.ICON_TOOL_JITTER
	) var tool_jitter_apply: Callable = _execute_tool_jitter

@export_subgroup("Subdivide", "tool_subdivide_")
@export_tool_button(
	"Apply", ShaperTech.ICON_TOOL_SUBDIVIDE
	) var tool_subdivide_apply: Callable = _execute_tool_subdivide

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
var _is_editor: bool
var _is_initialized: bool

var _parent: Node
var _parent_origin: Vector2

var _mesh: STMesh
var _pivot: STPivot3D
var _array_mesh: ArrayMesh
var _surface_tool: SurfaceTool

var _points: PackedVector2Array
var _indices: PackedInt32Array
var _points_top: PackedVector2Array
var _points_bottom: PackedVector2Array

var _points_size: int
var _rotation_offset: float
var _rotation_transform: Transform2D
#endregion

#region Public Methods
static func get_all_nodes() -> Array[STPolygon]:
	return Array(
		STUtilsNodes.get_nodes_in_group(NAME), TYPE_OBJECT, &"Polygon2D", STPolygon
		) as Array[STPolygon]


static func get_all_nodes_by_index(index: int) -> Array[STPolygon]:
	return get_all_nodes().filter(
		func(node: STPolygon) -> bool: return node.id_index == index
		)


func build() -> void:
	#region Reset
	_array_mesh = null
	_surface_tool = null
	
	_points.clear()
	_indices.clear()
	_points_top.clear()
	_points_bottom.clear()
	
	_points_size = 0
	_rotation_offset = 0.0
	_rotation_transform = Transform2D.IDENTITY
	#endregion
	
	#region Init
	if not _is_initialized:
		if color == Color.WHITE:
			color = STPolygonData.DEFAULT_EDITOR_COLOR
		
		texture = ShaperTech.TEXTURE_DEFAULT
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		_is_initialized = true
	#endregion
	
	#region Updates
	_update_resources()
	_update_parent()
	_update_nodes()
	_update_geometry_and_tools()
	_update_top()
	_update_bottom()
	_update_sides()
	_update_mesh()
	_update_collision()
	#endregion


func get_random_point() -> Vector2:
	return STUtilsPolygon.get_random_polygon_point(polygon)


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
		data = STPolygonData.new()
	
	if materials == null:
		materials = STPolygonMaterials.new()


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
	var ring_points_top: PackedVector2Array = (
		tool_offset_ring_points_top
		if tool_offset_ring_points_top.size() == _points_size
		else polygon
		)
	var ring_points_bottom: PackedVector2Array = (
		tool_offset_ring_points_bottom
		if tool_offset_ring_points_bottom.size() == _points_size
		else polygon
		)
	
	for point: Vector2 in polygon:
		_points.append((origin + _rotation_transform * point) / data.geometry_scale)
	
	for point: Vector2 in ring_points_top:
		_points_top.append((origin + _rotation_transform * point) / data.geometry_scale)
	
	for point: Vector2 in ring_points_bottom:
		_points_bottom.append((origin + _rotation_transform * point) / data.geometry_scale)
	
	_indices = Geometry2D.triangulate_polygon(_points)
	
	if _indices.is_empty() or _indices.size() % ShaperTech.COUNT_TRIANGLE_INDEX != 0:
		return
	
	_array_mesh = ArrayMesh.new()
	_surface_tool = SurfaceTool.new()


func _update_top() -> void:
	if _points.is_empty() or _surface_tool == null:
		return
	
	var top_material: Material = materials.get_top_material()
	
	if top_material == null:
		return
	
	var top_rotation: float = materials.get_top_rotation()
	var top_reverse_faces_mode: ShaperTech.MaterialReverseFacesMode = (
		materials.get_top_reverse_faces_mode()
		)
	var top_is_reversed: bool = STUtilsMaterials.get_polygon_reverse_faces(
		top_reverse_faces_mode, _points, _indices
		)
	var top_tile_horizontal: bool = materials.get_top_tile_horizontal()
	var top_tile_vertical: bool = materials.get_top_tile_vertical()
	var top_texture_direction: Vector2 = materials.get_top_texture_direction()
	var top_modulate: Color = (
		materials.get_top_modulate() * STUtilsHierarchy.get_container_modulate(self)
		)
	var min_point: Vector2 = _points[0]
	var max_point: Vector2 = _points[0]
	
	for point: Vector2 in _points:
		min_point.x = minf(min_point.x, point.x)
		min_point.y = minf(min_point.y, point.y)
		max_point.x = maxf(max_point.x, point.x)
		max_point.y = maxf(max_point.y, point.y)
	
	var points_size: Vector2 = max_point - min_point
	
	_surface_tool.clear()
	_surface_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_surface_tool.set_material(STUtilsMaterials.get_modulated_material(top_material, top_modulate))
	_surface_tool.set_color(top_modulate)
	
	for point_idx: int in range(0, _indices.size(), ShaperTech.COUNT_TRIANGLE_INDEX):
		var i0: int = _indices[point_idx]
		var i1: int = _indices[point_idx + 1]
		var i2: int = _indices[point_idx + 2]
		
		var p0: Vector2 = STUtilsMaterials.get_uv(
			_points[i0],
			min_point,
			points_size.x,
			points_size.y,
			top_tile_horizontal,
			top_tile_vertical,
			top_texture_direction
			)
		var p1: Vector2 = STUtilsMaterials.get_uv(
			_points[i1],
			min_point,
			points_size.x,
			points_size.y,
			top_tile_horizontal,
			top_tile_vertical,
			top_texture_direction
			)
		var p2: Vector2 = STUtilsMaterials.get_uv(
			_points[i2],
			min_point,
			points_size.x,
			points_size.y,
			top_tile_horizontal,
			top_tile_vertical,
			top_texture_direction
			)
		
		var u0: Vector2 = STUtilsMaterials.rotate_uv(p0, top_rotation)
		var u1: Vector2 = STUtilsMaterials.rotate_uv(p1, top_rotation)
		var u2: Vector2 = STUtilsMaterials.rotate_uv(p2, top_rotation)
		
		var v0: Vector3 = Vector3(
			_points_top[i0].x + data.geometry_skew_top_x,
			data.geometry_height,
			_points_top[i0].y + data.geometry_skew_top_y
			)
		var v1: Vector3 = Vector3(
			_points_top[i1].x + data.geometry_skew_top_x,
			data.geometry_height,
			_points_top[i1].y + data.geometry_skew_top_y
			)
		var v2: Vector3 = Vector3(
			_points_top[i2].x + data.geometry_skew_top_x,
			data.geometry_height,
			_points_top[i2].y + data.geometry_skew_top_y
			)
		
		if top_is_reversed:
			_surface_tool.set_uv(u2); _surface_tool.add_vertex(v2)
			_surface_tool.set_uv(u1); _surface_tool.add_vertex(v1)
			_surface_tool.set_uv(u0); _surface_tool.add_vertex(v0)
		
		else:
			_surface_tool.set_uv(u0); _surface_tool.add_vertex(v0)
			_surface_tool.set_uv(u1); _surface_tool.add_vertex(v1)
			_surface_tool.set_uv(u2); _surface_tool.add_vertex(v2)
	
	STUtilsMesh.finish_surface(_surface_tool, _array_mesh)


func _update_bottom() -> void:
	if _points.is_empty() or _surface_tool == null:
		return
	
	var bottom_material: Material = materials.get_bottom_material()
	
	if bottom_material == null:
		return
	
	var bottom_rotation: float = materials.get_bottom_rotation()
	var bottom_reverse_faces_mode: ShaperTech.MaterialReverseFacesMode = (
		materials.get_bottom_reverse_faces_mode()
		)
	var bottom_is_reversed: bool = STUtilsMaterials.get_polygon_reverse_faces(
		bottom_reverse_faces_mode, _points, _indices
		)
	var bottom_tile_horizontal: bool = materials.get_bottom_tile_horizontal()
	var bottom_tile_vertical: bool = materials.get_bottom_tile_vertical()
	var bottom_texture_direction: Vector2 = materials.get_bottom_texture_direction()
	var bottom_modulate: Color = (
		materials.get_bottom_modulate() * STUtilsHierarchy.get_container_modulate(self)
		)
	var min_point: Vector2 = _points[0]
	var max_point: Vector2 = _points[0]
	
	for point: Vector2 in _points:
		min_point.x = minf(min_point.x, point.x)
		min_point.y = minf(min_point.y, point.y)
		max_point.x = maxf(max_point.x, point.x)
		max_point.y = maxf(max_point.y, point.y)
	
	var points_size: Vector2 = max_point - min_point
	
	_surface_tool.clear()
	_surface_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_surface_tool.set_material(
		STUtilsMaterials.get_modulated_material(bottom_material, bottom_modulate)
		)
	_surface_tool.set_color(bottom_modulate)
	
	for point_idx: int in range(0, _indices.size(), ShaperTech.COUNT_TRIANGLE_INDEX):
		var i0: int = _indices[point_idx]
		var i1: int = _indices[point_idx + 1]
		var i2: int = _indices[point_idx + 2]
	
		var p0: Vector2 = STUtilsMaterials.get_uv(
			_points[i2],
			min_point,
			points_size.x,
			points_size.y,
			bottom_tile_horizontal,
			bottom_tile_vertical,
			bottom_texture_direction
			)
		var p1: Vector2 = STUtilsMaterials.get_uv(
			_points[i1],
			min_point,
			points_size.x,
			points_size.y,
			bottom_tile_horizontal,
			bottom_tile_vertical,
			bottom_texture_direction
			)
		var p2: Vector2 = STUtilsMaterials.get_uv(
			_points[i0],
			min_point,
			points_size.x,
			points_size.y,
			bottom_tile_horizontal,
			bottom_tile_vertical,
			bottom_texture_direction
			)
	
		var u0: Vector2 = STUtilsMaterials.rotate_uv(p0, bottom_rotation)
		var u1: Vector2 = STUtilsMaterials.rotate_uv(p1, bottom_rotation)
		var u2: Vector2 = STUtilsMaterials.rotate_uv(p2, bottom_rotation)
		
		var v0: Vector3 = Vector3(
			_points_bottom[i2].x + data.geometry_skew_bottom_x,
			0.0,
			_points_bottom[i2].y + data.geometry_skew_bottom_y
			)
		var v1: Vector3 = Vector3(
			_points_bottom[i1].x + data.geometry_skew_bottom_x,
			0.0,
			_points_bottom[i1].y + data.geometry_skew_bottom_y
			)
		var v2: Vector3 = Vector3(
			_points_bottom[i0].x + data.geometry_skew_bottom_x,
			0.0,
			_points_bottom[i0].y + data.geometry_skew_bottom_y
			)
		
		if bottom_is_reversed:
			_surface_tool.set_uv(u2); _surface_tool.add_vertex(v2)
			_surface_tool.set_uv(u1); _surface_tool.add_vertex(v1)
			_surface_tool.set_uv(u0); _surface_tool.add_vertex(v0)
		
		else:
			_surface_tool.set_uv(u0); _surface_tool.add_vertex(v0)
			_surface_tool.set_uv(u1); _surface_tool.add_vertex(v1)
			_surface_tool.set_uv(u2); _surface_tool.add_vertex(v2)
	
	STUtilsMesh.finish_surface(_surface_tool, _array_mesh)


func _update_sides() -> void:
	var sides_material: Material = materials.get_sides_material()
	
	if _points.is_empty() or sides_material == null or _surface_tool == null:
		return
	
	var sides_rotation: float = materials.get_sides_rotation()
	var sides_reverse_faces_mode: ShaperTech.MaterialReverseFacesMode = (
		materials.get_sides_reverse_faces_mode()
		)
	var sides_is_reversed: bool
	var sides_tile_horizontal: bool = materials.get_sides_tile_horizontal()
	var sides_tile_vertical: bool = materials.get_sides_tile_vertical()
	var sides_texture_direction: Vector2 = materials.get_sides_texture_direction()
	var sides_modulate: Color = (
		materials.get_sides_modulate() * STUtilsHierarchy.get_container_modulate(self)
		)
	
	match sides_reverse_faces_mode:
		ShaperTech.MaterialReverseFacesMode.ENABLED:
			sides_is_reversed = true
		
		ShaperTech.MaterialReverseFacesMode.AUTOMATIC:
			sides_is_reversed = Geometry2D.is_polygon_clockwise(_points)
	
	var segment_heights: PackedFloat64Array
	var accumulated_perimeter: float = 0.0
	var perimeter_length: float = 0.0
	
	_surface_tool.clear()
	_surface_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_surface_tool.set_material(
		STUtilsMaterials.get_modulated_material(sides_material, sides_modulate)
		)
	_surface_tool.set_color(sides_modulate)
	
	for point_idx: int in _points_size:
		var next_point_idx: int = (point_idx + 1) % _points_size
		var segment_height: float = (_points[next_point_idx] - _points[point_idx]).length()
		
		segment_heights.append(segment_height)
		perimeter_length += segment_height
	
	for point_idx: int in _points_size:
		var next_point_idx: int = (point_idx + 1) % _points_size
		
		var segment_length: float = segment_heights[point_idx]
		
		var u0: float = accumulated_perimeter
		var u1: float = (accumulated_perimeter + segment_length)
		
		var v0: float = 0.0
		var v1: float = data.geometry_height
		
		var v_top1: Vector3 = Vector3(
			_points_top[point_idx].x + data.geometry_skew_top_x,
			data.geometry_height,
			_points_top[point_idx].y + data.geometry_skew_top_y
			)
		var v_top2: Vector3 = Vector3(
			_points_top[next_point_idx].x + data.geometry_skew_top_x,
			data.geometry_height,
			_points_top[next_point_idx].y + data.geometry_skew_top_y
			)
		var v_bot1: Vector3 = Vector3(
			_points_bottom[point_idx].x + data.geometry_skew_bottom_x,
			0.0,
			_points_bottom[point_idx].y + data.geometry_skew_bottom_y
			)
		var v_bot2: Vector3 = Vector3(
			_points_bottom[next_point_idx].x + data.geometry_skew_bottom_x,
			0.0,
			_points_bottom[next_point_idx].y + data.geometry_skew_bottom_y
			)
		
		var uv1: Vector2 = STUtilsMaterials.get_uv(
			Vector2(u1, v0),
			Vector2.ZERO,
			perimeter_length,
			data.geometry_height,
			sides_tile_horizontal,
			sides_tile_vertical,
			sides_texture_direction
			)
		var uv2: Vector2 = STUtilsMaterials.get_uv(
			Vector2(u1, v1),
			Vector2.ZERO,
			perimeter_length,
			data.geometry_height,
			sides_tile_horizontal,
			sides_tile_vertical,
			sides_texture_direction
			)
		var uv3: Vector2 = STUtilsMaterials.get_uv(
			Vector2(u0, v1),
			Vector2.ZERO,
			perimeter_length,
			data.geometry_height,
			sides_tile_horizontal,
			sides_tile_vertical,
			sides_texture_direction
			)
		var uv4: Vector2 = STUtilsMaterials.get_uv(
			Vector2(u0, v0),
			Vector2.ZERO,
			perimeter_length,
			data.geometry_height,
			sides_tile_horizontal,
			sides_tile_vertical,
			sides_texture_direction
			)
		
		uv1 = STUtilsMaterials.rotate_uv(uv1, sides_rotation)
		uv2 = STUtilsMaterials.rotate_uv(uv2, sides_rotation)
		uv3 = STUtilsMaterials.rotate_uv(uv3, sides_rotation)
		uv4 = STUtilsMaterials.rotate_uv(uv4, sides_rotation)
		
		if sides_is_reversed:
			_surface_tool.set_uv(uv1); _surface_tool.add_vertex(v_bot1)
			_surface_tool.set_uv(uv2); _surface_tool.add_vertex(v_top1)
			_surface_tool.set_uv(uv3); _surface_tool.add_vertex(v_top2)
			
			_surface_tool.set_uv(uv4); _surface_tool.add_vertex(v_bot2)
			_surface_tool.set_uv(uv1); _surface_tool.add_vertex(v_bot1)
			_surface_tool.set_uv(uv3); _surface_tool.add_vertex(v_top2)
		
		else:
			_surface_tool.set_uv(uv3); _surface_tool.add_vertex(v_top2)
			_surface_tool.set_uv(uv2); _surface_tool.add_vertex(v_top1)
			_surface_tool.set_uv(uv1); _surface_tool.add_vertex(v_bot1)
			
			_surface_tool.set_uv(uv3); _surface_tool.add_vertex(v_top2)
			_surface_tool.set_uv(uv1); _surface_tool.add_vertex(v_bot1)
			_surface_tool.set_uv(uv4); _surface_tool.add_vertex(v_bot2)
		
		accumulated_perimeter += segment_heights[point_idx]
	
	STUtilsMesh.finish_surface(_surface_tool, _array_mesh)


func _update_mesh() -> void:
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


func _execute_tool_offset(mode: bool) -> void:
	if tool_offset_target_top != tool_offset_target_bottom:
		var use_top: bool = tool_offset_target_top
		var offsetted: PackedVector2Array = STUtilsPolygon.get_offsetted_polygon(
			_get_ring_target_points(use_top), mode, tool_offset_delta
			)
		
		if offsetted.size() == polygon.size():
			_set_ring_target_points(use_top, offsetted)
	
	else:
		var offsetted: PackedVector2Array = STUtilsPolygon.get_offsetted_polygon(
			polygon, mode, tool_offset_delta
			)
		
		if offsetted.size() == polygon.size():
			tool_offset_ring_points_top = offsetted
			tool_offset_ring_points_bottom = offsetted
	
	build()


func _execute_tool_flip(mode: bool) -> void:
	polygon = STUtilsPolygon.get_flipped_polygon(polygon, mode)
	
	if not tool_offset_ring_points_top.is_empty():
		tool_offset_ring_points_top = STUtilsPolygon.get_flipped_polygon(
			tool_offset_ring_points_top, mode
			)
	
	if not tool_offset_ring_points_bottom.is_empty():
		tool_offset_ring_points_bottom = STUtilsPolygon.get_flipped_polygon(
			tool_offset_ring_points_bottom, mode
			)
	
	build()


func _execute_tool_jitter() -> void:
	if tool_jitter_target_top != tool_jitter_target_bottom:
		var use_top: bool = tool_jitter_target_top
		var jittered: PackedVector2Array = STUtilsPolygon.get_jittered_polygon(
			_get_ring_target_points(use_top), tool_jitter_min, tool_jitter_max, tool_jitter_seed
			)
		
		if jittered.size() == polygon.size():
			_set_ring_target_points(use_top, jittered)
	
	else:
		var jittered: PackedVector2Array = STUtilsPolygon.get_jittered_polygon(
			polygon, tool_jitter_min, tool_jitter_max, tool_jitter_seed
			)
		
		if jittered.size() == polygon.size():
			tool_offset_ring_points_top = jittered
			tool_offset_ring_points_bottom = jittered
	
	build()


func _execute_tool_subdivide() -> void:
	var subdivided: PackedVector2Array = STUtilsPolygon.get_subdivided_polygon(polygon)
	
	if subdivided.size() >= ShaperTech.MIN_POLYGON_POINTS:
		polygon = subdivided
		tool_offset_ring_points_top = PackedVector2Array()
		tool_offset_ring_points_bottom = PackedVector2Array()
	
	build()


func _get_ring_target_points(use_top: bool) -> PackedVector2Array:
	var ring_points: PackedVector2Array = (
		tool_offset_ring_points_top if use_top else tool_offset_ring_points_bottom
		)
	
	return polygon if ring_points.is_empty() else ring_points


func _set_ring_target_points(use_top: bool, points: PackedVector2Array) -> void:
	if use_top:
		tool_offset_ring_points_top = points
	
	else:
		tool_offset_ring_points_bottom = points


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
		tool_offset_ring_points_top = PackedVector2Array()
		tool_offset_ring_points_bottom = PackedVector2Array()
	
	build()


func _set_data(arg: STPolygonData) -> void:
	data = STPolygonData.new() if arg == null else arg


func _set_materials(arg: STPolygonMaterials) -> void:
	materials = STPolygonMaterials.new() if arg == null else arg


func _to_string() -> String:
	return "%s(points: %d, height: %.2f, scale: %.2f)" % [
		NAME,
		_points_size,
		data.geometry_height if data != null else 0.0,
		data.geometry_scale if data != null else ShaperTech.DEFAULT_GEOMETRY_SCALE,
		]
#endregion
