@icon("../resources/icons/st_terrain_layer.svg")
@tool
class_name STTerrainLayer extends Polygon2D

#region Constants
const NAME: String = "STTerrainLayer"
#endregion

#region Exports
@export_tool_button("Build", ShaperTech.ICON_TOOL_BUILD) var tool_call_build: Callable = build
@export var data: STTerrainLayerData: set = _set_data
@export var materials: STTerrainLayerMaterials: set = _set_materials

@export_group("Parent", "parent_")
@export var parent_custom_node: Node
@export var parent_sync_position: bool = true

@export_group("Tools", "tool_")
@export_subgroup("Offset", "tool_offset_")
@export var tool_offset_delta: float
@export var tool_offset_ring_points: PackedVector2Array
@export_tool_button(
	"Expand", ShaperTech.ICON_TOOL_OFFSET_EXPAND
	) var tool_offset_expand: Callable = _execute_tool_offset.bind(true)
@export_tool_button(
	"Shrink", ShaperTech.ICON_TOOL_OFFSET_SHRINK
	) var tool_offset_shrink: Callable = _execute_tool_offset.bind(false)
#endregion

#region Private Variables
var _is_editor: bool

var _parent: Node
var _parent_origin: Vector2

var _mesh: STMesh
var _array_mesh: ArrayMesh
var _surface_tool: SurfaceTool

var _points: PackedVector2Array
var _top_points: PackedVector2Array
var _top_indices: PackedInt32Array

var _points_size: int
var _rotation_transform: Transform2D
var _below_height: float
#endregion

#region Public Methods
func build() -> void:
	#region Reset
	_array_mesh = null
	_surface_tool = null
	
	_points.clear()
	_top_points.clear()
	_top_indices.clear()
	
	_points_size = 0
	_rotation_transform = Transform2D.IDENTITY
	_below_height = 0.0
	#endregion
	
	#region Updates
	_update_resources()
	_update_parent()
	_update_nodes()
	_update_geometry_and_tools()
	_update_top()
	_update_sides()
	_update_mesh()
	_update_collision()
	#endregion


func get_random_point() -> Vector2:
	return STUtilsPolygon.get_random_polygon_point(polygon)


func get_effective_height() -> float:
	return data.geometry_height + STUtilsHierarchy.get_container_terrain_layer_auto_height(self)


func get_collision() -> StaticBody3D:
	return STUtilsNodes.get_collision(_mesh)


func get_collision_shape() -> CollisionShape3D:
	return STUtilsNodes.get_collision_shape(_mesh)
#endregion

#region Private Methods
func _notification(what: int) -> void:
	if _mesh == null or data == null:
		return
	
	match what:
		NOTIFICATION_VISIBILITY_CHANGED when data.geometry_sync_visibility:
			_mesh.visible = is_visible_in_tree()


func _ready() -> void:
	_is_editor = Engine.is_editor_hint()
	_update_resources()


func _update_resources() -> void:
	if data == null:
		data = STTerrainLayerData.new()
	
	if materials == null:
		materials = STTerrainLayerMaterials.new()


func _update_parent() -> void:
	_parent = self if parent_custom_node == null else parent_custom_node
	_parent_origin = STUtilsHierarchy.get_parent_origin(
		self, _parent, parent_sync_position, data.geometry_scale
		)


func _update_nodes() -> void:
	_mesh = STUtilsNodes.update_mesh_node(self, _parent, _mesh)


func _get_sibling_layers() -> Array[STTerrainLayer]:
	var siblings: Array[STTerrainLayer]
	var parent_node: Node = get_parent()
	
	if not is_instance_valid(parent_node):
		return siblings
	
	for child: Node in parent_node.get_children():
		if child is STTerrainLayer and child != self:
			siblings.append(child as STTerrainLayer)
	
	return siblings


func _get_height_below(siblings: Array[STTerrainLayer]) -> float:
	var height_below: float = 0.0
	var effective_height: float = get_effective_height()
	
	for sibling: STTerrainLayer in siblings:
		if sibling.data != null and sibling.get_effective_height() < effective_height:
			height_below = maxf(height_below, sibling.get_effective_height())
	
	return height_below


func _get_higher_union(siblings: Array[STTerrainLayer]) -> PackedVector2Array:
	var union_points: PackedVector2Array
	var effective_height: float = get_effective_height()
	
	for sibling: STTerrainLayer in siblings:
		if sibling.data != null and sibling.get_effective_height() > effective_height:
			union_points = STUtilsPolygon.get_merged_polygon(union_points, sibling.polygon)
	
	return union_points


func _update_geometry_and_tools() -> void:
	_points_size = polygon.size()
	
	if _points_size < ShaperTech.MIN_POLYGON_POINTS:
		return
	
	if data.geometry_scale <= 0.0:
		push_error(ShaperTech.ERROR_GEOMETRY_SCALE_MUST_BE_POSITIVE % NAME)
		return
	
	_rotation_transform = Transform2D(
		deg_to_rad(data.geometry_rotation) + STUtilsHierarchy.get_container_rotation(self),
		Vector2.ZERO
		)
	
	var origin: Vector2 = _parent_origin + Vector2(
		data.geometry_position_offset.x, data.geometry_position_offset.z
		)
	var ring_points: PackedVector2Array = (
		tool_offset_ring_points if tool_offset_ring_points.size() == _points_size else polygon
		)
	var siblings: Array[STTerrainLayer] = _get_sibling_layers()
	var higher_union: PackedVector2Array = _get_higher_union(siblings)
	var top_source_points: PackedVector2Array = STUtilsPolygon.get_clipped_polygon(
		ring_points, higher_union
		)
	
	_below_height = _get_height_below(siblings)
	
	for point: Vector2 in ring_points:
		_points.append((origin + _rotation_transform * point) / data.geometry_scale)
	
	for point: Vector2 in top_source_points:
		_top_points.append((origin + _rotation_transform * point) / data.geometry_scale)
	
	_top_indices = Geometry2D.triangulate_polygon(_top_points)
	_array_mesh = ArrayMesh.new()
	_surface_tool = SurfaceTool.new()


func _update_top() -> void:
	if (
		_top_points.is_empty() or _surface_tool == null
		or _top_indices.is_empty() or _top_indices.size() % ShaperTech.TRIANGLE_INDEX_COUNT != 0
		):
			return
	
	var top_material: Material = materials.get_top_material()
	
	if top_material == null:
		return
	
	var top_rotation: float = materials.get_top_rotation()
	var top_reverse_faces_mode: ShaperTech.MaterialReverseFacesMode = (
		materials.get_top_reverse_faces_mode()
		)
	var top_is_reversed: bool = STUtilsMaterials.get_polygon_reverse_faces(
		top_reverse_faces_mode, _top_points, _top_indices
		)
	var top_tile_horizontal: bool = materials.get_top_tile_horizontal()
	var top_tile_vertical: bool = materials.get_top_tile_vertical()
	var top_texture_direction: Vector2 = materials.get_top_texture_direction()
	var top_modulate: Color = (
		materials.get_top_modulate() * STUtilsHierarchy.get_container_modulate(self)
		)
	var effective_height: float = get_effective_height()
	var min_point: Vector2 = _top_points[0]
	var max_point: Vector2 = _top_points[0]
	
	for point: Vector2 in _top_points:
		min_point.x = minf(min_point.x, point.x)
		min_point.y = minf(min_point.y, point.y)
		max_point.x = maxf(max_point.x, point.x)
		max_point.y = maxf(max_point.y, point.y)
	
	var points_size: Vector2 = max_point - min_point
	
	_surface_tool.clear()
	_surface_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_surface_tool.set_material(STUtilsMaterials.get_modulated_material(top_material, top_modulate))
	
	for point_idx: int in range(0, _top_indices.size(), ShaperTech.TRIANGLE_INDEX_COUNT):
		var i0: int = _top_indices[point_idx]
		var i1: int = _top_indices[point_idx + 1]
		var i2: int = _top_indices[point_idx + 2]
		
		var u0: Vector2 = STUtilsMaterials.get_rotated_uv(
			_top_points[i0],
			min_point,
			points_size.x,
			points_size.y,
			top_tile_horizontal,
			top_tile_vertical,
			top_texture_direction,
			top_rotation
			)
		var u1: Vector2 = STUtilsMaterials.get_rotated_uv(
			_top_points[i1],
			min_point,
			points_size.x,
			points_size.y,
			top_tile_horizontal,
			top_tile_vertical,
			top_texture_direction,
			top_rotation
			)
		var u2: Vector2 = STUtilsMaterials.get_rotated_uv(
			_top_points[i2],
			min_point,
			points_size.x,
			points_size.y,
			top_tile_horizontal,
			top_tile_vertical,
			top_texture_direction,
			top_rotation
			)
		
		var v0: Vector3 = Vector3(_top_points[i0].x, effective_height, _top_points[i0].y)
		var v1: Vector3 = Vector3(_top_points[i1].x, effective_height, _top_points[i1].y)
		var v2: Vector3 = Vector3(_top_points[i2].x, effective_height, _top_points[i2].y)
		
		STUtilsMesh.add_triangle(
			_surface_tool, u0, v0, u1, v1, u2, v2, top_is_reversed, top_modulate
			)
	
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
	
	var points_size: int = _points.size()
	var segment_heights: PackedFloat64Array
	var accumulated_perimeter: float = 0.0
	var perimeter_length: float = 0.0
	var effective_height: float = get_effective_height()
	var wall_height: float = effective_height - _below_height
	var effective_slope_percentage: float = (
		data.slope_percentage + STUtilsHierarchy.get_container_terrain_slope_percentage(self)
		)
	var effective_slope_segments: int = maxi(
		data.slope_segments + STUtilsHierarchy.get_container_terrain_slope_segments(self), 1
		)
	var effective_curve_value: float = clampf(
		data.slope_curve_value + STUtilsHierarchy.get_container_terrain_slope_curve_value(self),
		-1.0,
		1.0,
		)
	var effective_curve_strength: float = maxf(
		data.slope_curve_strength
		+ STUtilsHierarchy.get_container_terrain_slope_curve_strength(self),
		1.0,
		)
	var row_heights: PackedFloat64Array
	var rows: Array[PackedVector2Array]
	
	_surface_tool.clear()
	_surface_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_surface_tool.set_material(
		STUtilsMaterials.get_modulated_material(sides_material, sides_modulate)
		)
	
	for point_idx: int in points_size:
		var next_point_idx: int = (point_idx + 1) % points_size
		var segment_length: float = (_points[next_point_idx] - _points[point_idx]).length()
		
		segment_heights.append(segment_length)
		perimeter_length += segment_length
	
	for row_idx: int in effective_slope_segments + 1:
		var t: float = float(row_idx) / float(effective_slope_segments)
		var offset_fraction: float = lerpf(t, pow(t, effective_curve_strength), effective_curve_value)
		var offset_distance: float = offset_fraction * effective_slope_percentage * wall_height
		var row: PackedVector2Array
		
		for point_idx: int in points_size:
			row.append(
				_points[point_idx] + STUtilsPolygon.get_vertex_normal(_points, point_idx)
				* offset_distance
				)
		
		row_heights.append(lerpf(effective_height, _below_height, t))
		rows.append(row)
	
	for point_idx: int in points_size:
		var next_point_idx: int = (point_idx + 1) % points_size
		var segment_length: float = segment_heights[point_idx]
		
		var u0: float = accumulated_perimeter
		var u1: float = accumulated_perimeter + segment_length
		
		for band: int in effective_slope_segments:
			var v_top: float = row_heights[band] - _below_height
			var v_bot: float = row_heights[band + 1] - _below_height
			
			var uv1: Vector2 = STUtilsMaterials.get_rotated_uv(
				Vector2(u1, v_bot),
				Vector2.ZERO,
				perimeter_length,
				wall_height,
				sides_tile_horizontal,
				sides_tile_vertical,
				sides_texture_direction,
				sides_rotation
				)
			var uv2: Vector2 = STUtilsMaterials.get_rotated_uv(
				Vector2(u1, v_top),
				Vector2.ZERO,
				perimeter_length,
				wall_height,
				sides_tile_horizontal,
				sides_tile_vertical,
				sides_texture_direction,
				sides_rotation
				)
			var uv3: Vector2 = STUtilsMaterials.get_rotated_uv(
				Vector2(u0, v_top),
				Vector2.ZERO,
				perimeter_length,
				wall_height,
				sides_tile_horizontal,
				sides_tile_vertical,
				sides_texture_direction,
				sides_rotation
				)
			var uv4: Vector2 = STUtilsMaterials.get_rotated_uv(
				Vector2(u0, v_bot),
				Vector2.ZERO,
				perimeter_length,
				wall_height,
				sides_tile_horizontal,
				sides_tile_vertical,
				sides_texture_direction,
				sides_rotation
				)
			
			var v_top1: Vector3 = Vector3(
				rows[band][point_idx].x, row_heights[band], rows[band][point_idx].y
				)
			var v_top2: Vector3 = Vector3(
				rows[band][next_point_idx].x, row_heights[band], rows[band][next_point_idx].y
				)
			var v_bot1: Vector3 = Vector3(
				rows[band + 1][point_idx].x, row_heights[band + 1], rows[band + 1][point_idx].y
				)
			var v_bot2: Vector3 = Vector3(
				rows[band + 1][next_point_idx].x,
				row_heights[band + 1],
				rows[band + 1][next_point_idx].y
				)
			
			STUtilsMesh.add_quad(
				_surface_tool,
				uv1, v_bot1,
				uv2, v_top1,
				uv3, v_top2,
				uv4, v_bot2,
				sides_is_reversed,
				sides_modulate
				)
		
		accumulated_perimeter += segment_length
	
	STUtilsMesh.finish_surface(_surface_tool, _array_mesh)


func _update_mesh() -> void:
	_mesh.mesh = _array_mesh
	_mesh.position.y = (
		data.geometry_position_offset.y + STUtilsHierarchy.get_container_height_offset(self)
		)
	_mesh.visible = is_visible_in_tree() if data.geometry_sync_visibility else true


func _update_collision() -> void:
	STUtilsNodes.update_collision(
		_mesh,
		data.collision_enabled and (not _is_editor or data.collision_enabled_in_editor),
		data.collision_layer,
		data.collision_mask,
		)


func _execute_tool_offset(mode: bool) -> void:
	var offsetted: PackedVector2Array = STUtilsPolygon.get_offsetted_polygon(
		polygon, mode, tool_offset_delta
		)
	
	if offsetted.size() == polygon.size():
		tool_offset_ring_points = offsetted
	
	build()


func _set_data(arg: STTerrainLayerData) -> void:
	data = STTerrainLayerData.new() if arg == null else arg


func _set_materials(arg: STTerrainLayerMaterials) -> void:
	materials = STTerrainLayerMaterials.new() if arg == null else arg


func _to_string() -> String:
	return "%s(points: %d, height: %.2f, scale: %.2f)" % [
		NAME,
		_points_size,
		get_effective_height() if data != null else 0.0,
		data.geometry_scale if data != null else ShaperTech.DEFAULT_GEOMETRY_SCALE,
		]
#endregion
