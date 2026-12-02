@icon("../resources/icons/st_cable.svg")
@tool
class_name STCable extends Line2D

#region Constants
const NAME: String = "STCable"
const WIND_SHADER_PATH: String = (
	"res://modules/ShaperTech/resources/shaders/st_cable_wind.gdshader"
	)
#endregion

#region Exports
@export_tool_button("Build", ShaperTech.ICON_TOOL_BUILD) var tool_call_build: Callable = build
@export var data: STCableData: set = _set_data
@export var materials: STCableMaterials: set = _set_materials

@export_group("Parent", "parent_")
@export var parent_custom_node: Node
@export var parent_sync_position: bool = true

@export_group("Pivot", "pivot_")
@export var pivot_enabled: bool = false
@export var pivot_external: Node3D
#endregion

#region Private Variables
var _is_editor: bool

var _parent: Node
var _parent_origin: Vector2

var _mesh: STMesh
var _pivot: STPivot3D
var _array_mesh: ArrayMesh
var _surface_tool: SurfaceTool
var _wind_material: ShaderMaterial

var _centerline: PackedVector3Array
var _centerline_distances: PackedFloat32Array
var _sway_weights: PackedFloat32Array

var _segments: int
var _sides: int
#endregion

#region Public Methods
func build() -> void:
	#region Reset
	_array_mesh = null
	_surface_tool = null
	
	_centerline.clear()
	_centerline_distances.clear()
	_sway_weights.clear()
	
	_segments = 0
	_sides = 0
	#endregion
	
	#region Updates
	_update_resources()
	_update_parent()
	_update_nodes()
	_update_geometry()
	_update_tube()
	_update_mesh()
	_update_collision()
	#endregion


func get_centerline_points() -> PackedVector3Array:
	return _centerline


func get_collision() -> StaticBody3D:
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
	_is_editor = Engine.is_editor_hint()
	_update_resources()


func _update_resources() -> void:
	if data == null:
		data = STCableData.new()
	
	if materials == null:
		materials = STCableMaterials.new()


func _update_parent() -> void:
	_parent = self if parent_custom_node == null else parent_custom_node
	_parent_origin = STUtilsHierarchy.get_parent_origin(
		self, _parent, parent_sync_position, data.geometry_scale
		)


func _update_nodes() -> void:
	_pivot = STUtilsNodes.update_pivot_parent(self, _parent, pivot_enabled, pivot_external, _pivot)
	_mesh = STUtilsNodes.update_mesh_node(self, get_pivot() if get_pivot() != null else _parent, _mesh)


func _update_geometry() -> void:
	if points.size() != ShaperTech.CABLE_POINT_COUNT:
		return
	
	if data.geometry_scale <= 0.0:
		push_error(ShaperTech.ERROR_GEOMETRY_SCALE_MUST_BE_POSITIVE % NAME)
		return
	
	if data.geometry_tube_radius <= 0.0:
		push_error(ShaperTech.ERROR_CABLE_RADIUS_MUST_BE_POSITIVE % NAME)
		return
	
	var rotation_transform: Transform2D = Transform2D(
		deg_to_rad(data.geometry_rotation) + STUtilsHierarchy.get_container_rotation(self),
		Vector2.ZERO
		)
	var point_origin: Vector2 = _parent_origin + Vector2(
		data.geometry_position_offset.x, data.geometry_position_offset.z
		)
	var point_0: Vector2 = (point_origin + rotation_transform * points[0]) / data.geometry_scale
	var point_1: Vector2 = (point_origin + rotation_transform * points[1]) / data.geometry_scale
	
	_segments = maxi(ShaperTech.MIN_CURVE_SEGMENTS, data.geometry_tube_segments)
	_sides = maxi(ShaperTech.MIN_CABLE_SIDES, data.geometry_tube_sides)
	
	var accumulated_distance: float = 0.0
	
	for point_idx: int in range(_segments + 1):
		var t: float = float(point_idx) / float(_segments)
		var sway_weight: float = sin(t * PI)
		var position_2d: Vector2 = point_0.lerp(point_1, t)
		var height: float = (
			lerpf(data.geometry_height_start, data.geometry_height_end, t)
			- data.geometry_sag * sway_weight
			)
		var center: Vector3 = Vector3(position_2d.x, height, position_2d.y)
		
		_centerline.append(center)
		_sway_weights.append(sway_weight)
		
		if point_idx == 0:
			_centerline_distances.append(0.0)
		
		else:
			accumulated_distance += center.distance_to(_centerline[point_idx - 1])
			_centerline_distances.append(accumulated_distance)
	
	_array_mesh = ArrayMesh.new()
	_surface_tool = SurfaceTool.new()


func _update_tube() -> void:
	if _centerline.size() < 2 or _surface_tool == null:
		return
	
	var base_material: Material = materials.get_cable_material()
	
	if base_material == null:
		return
	
	var cable_material: Material = (
		_get_wind_material(base_material) if data.geometry_wind_enabled else base_material
		)
	var cable_rotation: float = materials.get_cable_rotation()
	var cable_reverse_faces: bool = STUtilsMaterials.get_reverse_faces(
		materials.get_cable_reverse_faces_mode()
		)
	var cable_tile_horizontal: bool = materials.get_cable_tile_horizontal()
	var cable_tile_vertical: bool = materials.get_cable_tile_vertical()
	var cable_texture_direction: Vector2 = materials.get_cable_texture_direction()
	var cable_modulate: Color = (
		materials.get_cable_modulate() * STUtilsHierarchy.get_container_modulate(self)
		)
	
	var radius: float = data.geometry_tube_radius
	var circumference: float = TAU * radius
	var total_length: float = _centerline_distances[-1]
	
	# The cross-section frame uses a single fixed horizontal axis along the whole
	# span instead of a per-sample tangent frame. This avoids twist artifacts and
	# degeneracy on a perfectly vertical cable, and is visually indistinguishable
	# from a proper frame for a tube this thin relative to its length.
	var horizontal: Vector2 = Vector2(
		_centerline[-1].x - _centerline[0].x, _centerline[-1].z - _centerline[0].z
		)
	
	if horizontal.length_squared() < ShaperTech.MIN_DIRECTION_LENGTH:
		horizontal = Vector2.RIGHT
	
	else:
		horizontal = horizontal.normalized()
	
	var side_axis: Vector3 = Vector3(-horizontal.y, 0.0, horizontal.x) * radius
	var up_axis: Vector3 = Vector3.UP * radius
	
	_surface_tool.clear()
	_surface_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_surface_tool.set_material(STUtilsMaterials.get_modulated_material(cable_material, cable_modulate))
	_surface_tool.set_color(cable_modulate)
	
	for segment_idx: int in _segments:
		var u0: float = _centerline_distances[segment_idx]
		var u1: float = _centerline_distances[segment_idx + 1]
		var center_0: Vector3 = _centerline[segment_idx]
		var center_1: Vector3 = _centerline[segment_idx + 1]
		var sway_aux_0: Vector2 = Vector2(_sway_weights[segment_idx], 0.0)
		var sway_aux_1: Vector2 = Vector2(_sway_weights[segment_idx + 1], 0.0)
		
		for side_idx: int in _sides:
			var angle_0: float = TAU * float(side_idx) / float(_sides)
			var angle_1: float = TAU * float(side_idx + 1) / float(_sides)
			var offset_0: Vector3 = side_axis * cos(angle_0) + up_axis * sin(angle_0)
			var offset_1: Vector3 = side_axis * cos(angle_1) + up_axis * sin(angle_1)
			var v0: float = circumference * float(side_idx) / float(_sides)
			var v1: float = circumference * float(side_idx + 1) / float(_sides)
			
			var vertex_a: Vector3 = center_0 + offset_0
			var vertex_b: Vector3 = center_1 + offset_0
			var vertex_c: Vector3 = center_1 + offset_1
			var vertex_d: Vector3 = center_0 + offset_1
			
			var uv_a: Vector2 = STUtilsMaterials.get_rotated_uv(
				Vector2(u0, v0), Vector2.ZERO, total_length, circumference,
				cable_tile_horizontal, cable_tile_vertical, cable_texture_direction, cable_rotation
				)
			var uv_b: Vector2 = STUtilsMaterials.get_rotated_uv(
				Vector2(u1, v0), Vector2.ZERO, total_length, circumference,
				cable_tile_horizontal, cable_tile_vertical, cable_texture_direction, cable_rotation
				)
			var uv_c: Vector2 = STUtilsMaterials.get_rotated_uv(
				Vector2(u1, v1), Vector2.ZERO, total_length, circumference,
				cable_tile_horizontal, cable_tile_vertical, cable_texture_direction, cable_rotation
				)
			var uv_d: Vector2 = STUtilsMaterials.get_rotated_uv(
				Vector2(u0, v1), Vector2.ZERO, total_length, circumference,
				cable_tile_horizontal, cable_tile_vertical, cable_texture_direction, cable_rotation
				)
			
			STUtilsMesh.add_quad(
				_surface_tool,
				uv_a, vertex_a,
				uv_b, vertex_b,
				uv_c, vertex_c,
				uv_d, vertex_d,
				cable_reverse_faces,
				cable_modulate,
				sway_aux_0, sway_aux_0, sway_aux_1, sway_aux_1,
				)
	
	if data.geometry_tube_caps_enabled:
		_update_caps(side_axis, up_axis, cable_reverse_faces, cable_modulate)
	
	STUtilsMesh.finish_surface(_surface_tool, _array_mesh)


func _update_caps(
	side_axis: Vector3, up_axis: Vector3, reverse_faces: bool, modulate: Color
	) -> void:
		_add_cap(_centerline[0], _sway_weights[0], side_axis, up_axis, true, reverse_faces, modulate)
		_add_cap(
			_centerline[-1], _sway_weights[-1], side_axis, up_axis, false, reverse_faces, modulate
			)


func _add_cap(
	center: Vector3,
	sway_weight: float,
	side_axis: Vector3,
	up_axis: Vector3,
	at_start: bool,
	reverse_faces: bool,
	modulate: Color,
	) -> void:
		var sway_aux: Vector2 = Vector2(sway_weight, 0.0)
		var cap_uv_center: Vector2 = Vector2(0.5, 0.5)
		
		for side_idx: int in _sides:
			var angle_0: float = TAU * float(side_idx) / float(_sides)
			var angle_1: float = TAU * float(side_idx + 1) / float(_sides)
			var offset_0: Vector3 = side_axis * cos(angle_0) + up_axis * sin(angle_0)
			var offset_1: Vector3 = side_axis * cos(angle_1) + up_axis * sin(angle_1)
			var uv_0: Vector2 = Vector2(cos(angle_0), sin(angle_0)) * 0.5 + cap_uv_center
			var uv_1: Vector2 = Vector2(cos(angle_1), sin(angle_1)) * 0.5 + cap_uv_center
			
			STUtilsMesh.add_triangle(
				_surface_tool,
				cap_uv_center, center,
				uv_0, center + offset_0,
				uv_1, center + offset_1,
				reverse_faces != at_start,
				modulate,
				sway_aux, sway_aux, sway_aux,
				)


func _get_wind_material(base_material: Material) -> ShaderMaterial:
	if not is_instance_valid(_wind_material):
		_wind_material = ShaderMaterial.new()
		_wind_material.shader = load(WIND_SHADER_PATH) as Shader
	
	var albedo_texture: Texture2D = STUtilsMaterials.get_blend_fallback_texture()
	var albedo_color: Color = Color.WHITE
	
	if base_material is BaseMaterial3D:
		var base_3d_material: BaseMaterial3D = base_material as BaseMaterial3D
		
		albedo_color = base_3d_material.albedo_color
		
		if base_3d_material.albedo_texture != null:
			albedo_texture = base_3d_material.albedo_texture
	
	var wind_direction: Vector3 = data.geometry_wind_direction
	
	if wind_direction.length_squared() < ShaperTech.MIN_DIRECTION_LENGTH:
		wind_direction = Vector3.RIGHT
	
	else:
		wind_direction = wind_direction.normalized()
	
	_wind_material.set_shader_parameter("st_cable_albedo_texture", albedo_texture)
	_wind_material.set_shader_parameter("st_cable_albedo_color", albedo_color)
	_wind_material.set_shader_parameter("st_cable_wind_direction", wind_direction)
	_wind_material.set_shader_parameter("st_cable_wind_strength", data.geometry_wind_strength)
	_wind_material.set_shader_parameter("st_cable_wind_speed", data.geometry_wind_speed)
	_wind_material.set_shader_parameter("st_cable_wind_turbulence", data.geometry_wind_turbulence)
	
	return _wind_material


func _update_mesh() -> void:
	if _mesh == null:
		return
	
	_mesh.mesh = _array_mesh
	_mesh.position.y = (
		data.geometry_distance
		+ data.geometry_position_offset.y
		+ STUtilsHierarchy.get_container_height_offset(self)
		)
	_mesh.visible = is_visible_in_tree() if data.geometry_sync_visibility else true


func _update_collision() -> void:
	STUtilsNodes.update_collision(
		_mesh,
		data.collision_enabled and (not _is_editor or data.collision_enabled_in_editor),
		data.collision_layer,
		data.collision_mask,
		)


func _set_data(arg: STCableData) -> void:
	data = STCableData.new() if arg == null else arg


func _set_materials(arg: STCableMaterials) -> void:
	materials = STCableMaterials.new() if arg == null else arg


func _to_string() -> String:
	return "%s(radius: %.2f, sag: %.2f, scale: %.2f)" % [
		NAME,
		data.geometry_tube_radius if data != null else 0.0,
		data.geometry_sag if data != null else 0.0,
		data.geometry_scale if data != null else ShaperTech.DEFAULT_GEOMETRY_SCALE,
		]
#endregion
