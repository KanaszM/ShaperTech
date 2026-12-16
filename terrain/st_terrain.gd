@icon("../resources/icons/st_ico_terrain.svg")
@tool
class_name STTerrain extends Sprite2D

#region Constants
const NAME: StringName = &"STTerrain"
#endregion

#region Exports
@export_tool_button("Build", ShaperTech.ICON_TOOL_BUILD) var tool_call_build: Callable = build
@export var data: STTerrainData: set = _set_data
@export var materials: STTerrainMaterials: set = _set_materials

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
var _blend_material: ShaderMaterial

var _local_rect: Rect2
var _local_transform: Transform2D
var _noise: Noise
var _image: Image

var _grid_points: PackedVector3Array
var _grid_elevations: PackedFloat32Array
#endregion

#region Public Methods
static func get_all_nodes() -> Array[STTerrain]:
	return Array(
		STUtilsNodes.get_nodes_in_group(NAME), TYPE_OBJECT, &"Sprite2D", STTerrain
		) as Array[STTerrain]


static func get_all_nodes_by_index(index: int) -> Array[STTerrain]:
	return get_all_nodes().filter(
		func(node: STTerrain) -> bool: return node.id_index == index
		)


func build() -> void:
	#region Reset
	_array_mesh = null
	_surface_tool = null
	
	_local_rect = Rect2()
	_local_transform = Transform2D.IDENTITY
	_noise = null
	_image = null
	
	_grid_points.clear()
	_grid_elevations.clear()
	#endregion
	
	#region Updates
	_update_resources()
	_update_parent()
	_update_nodes()
	_update_geometry()
	_update_top()
	_update_mesh()
	_update_collision()
	#endregion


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
		data = STTerrainData.new()
	
	if materials == null:
		materials = STTerrainMaterials.new()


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


func _update_geometry() -> void:
	if texture == null:
		push_error(ShaperTech.ERROR_TERRAIN_TEXTURE_REQUIRED % NAME)
		return
	
	if data.geometry_scale <= 0.0:
		push_error(ShaperTech.ERROR_GEOMETRY_SCALE_MUST_BE_POSITIVE % NAME)
		return
	
	if (
		data.grid_resolution_x < STTerrainData.BOUNDS_GRID_RESOLUTION.x
		or data.grid_resolution_z < STTerrainData.BOUNDS_GRID_RESOLUTION.x
		):
			return
	
	var tex_size: Vector2 = region_rect.size if region_enabled else texture.get_size()
	var top_left: Vector2 = (-tex_size / 2.0 if centered else Vector2.ZERO) + offset
	
	_local_rect = Rect2(top_left, tex_size)
	_local_transform = Transform2D(rotation, scale, skew, Vector2.ZERO)
	
	if texture is NoiseTexture2D:
		_noise = (texture as NoiseTexture2D).noise
	
	else:
		var image: Image = texture.get_image()
		
		if image == null:
			push_error(ShaperTech.ERROR_TERRAIN_IMAGE_UNAVAILABLE % NAME)
			return
		
		if image.is_compressed():
			image.decompress()
		
		_image = image
	
	if _noise == null and _image == null:
		return
	
	var columns: int = data.grid_resolution_x + 1
	var rows: int = data.grid_resolution_z + 1
	var xz_offset: Vector2 = Vector2(
		data.geometry_position_offset.x, data.geometry_position_offset.z
		)
	var base_height: float = (
		data.geometry_starting_height
		+ data.geometry_position_offset.y
		+ STUtilsHierarchy.get_mesh_height_offset(self, _parent)
		)
	
	for j: int in rows:
		var v: float = float(j) / float(data.grid_resolution_z)
		
		for i: int in columns:
			var u: float = float(i) / float(data.grid_resolution_x)
			var local_point: Vector2 = _local_rect.position + Vector2(
				u * _local_rect.size.x, v * _local_rect.size.y
				)
			var point_xz: Vector2 = (
				(_parent_origin + xz_offset + _local_transform * local_point)
				/ data.geometry_scale
				)
			var elevation_ratio: float = _sample_elevation(u, v)
			var height: float = base_height + elevation_ratio * data.geometry_height_scale
			
			_grid_points.append(Vector3(point_xz.x, height, point_xz.y))
			_grid_elevations.append(elevation_ratio)
	
	_array_mesh = ArrayMesh.new()
	_surface_tool = SurfaceTool.new()


func _sample_elevation(u: float, v: float) -> float:
	var sample_u: float = 1.0 - u if flip_h else u
	var sample_v: float = 1.0 - v if flip_v else v
	var region_origin: Vector2 = region_rect.position if region_enabled else Vector2.ZERO
	var tex_size: Vector2 = region_rect.size if region_enabled else texture.get_size()
	
	if _noise != null:
		var raw: float = _noise.get_noise_2d(
			region_origin.x + sample_u * tex_size.x, region_origin.y + sample_v * tex_size.y
			)
		
		return clampf((raw + 1.0) / 2.0, 0.0, 1.0)
	
	var pixel_x: int = clampi(
		int(region_origin.x + sample_u * (tex_size.x - 1.0)), 0, _image.get_width() - 1
		)
	var pixel_y: int = clampi(
		int(region_origin.y + sample_v * (tex_size.y - 1.0)), 0, _image.get_height() - 1
		)
	
	return _image.get_pixel(pixel_x, pixel_y).r


func _update_top() -> void:
	if _grid_points.is_empty() or _surface_tool == null:
		return
	
	var is_blend: bool = materials.is_top_blend_enabled()
	var top_material: Material = _get_blend_material() if is_blend else materials.get_top_material()
	
	if top_material == null:
		return
	
	var top_rotation: float = materials.get_top_rotation()
	var top_tile_horizontal: bool = materials.get_top_tile_horizontal()
	var top_tile_vertical: bool = materials.get_top_tile_vertical()
	var top_texture_direction: Vector2 = materials.get_top_texture_direction()
	var top_modulate: Color = (
		materials.get_top_modulate() * STUtilsHierarchy.get_container_modulate(self)
		)
	var is_reversed: bool = STUtilsMaterials.get_reverse_faces(
		materials.get_top_reverse_faces_mode()
		)
	var columns: int = data.grid_resolution_x + 1
	var min_point: Vector2 = Vector2(_grid_points[0].x, _grid_points[0].z)
	var max_point: Vector2 = min_point
	
	for point: Vector3 in _grid_points:
		min_point.x = minf(min_point.x, point.x)
		min_point.y = minf(min_point.y, point.z)
		max_point.x = maxf(max_point.x, point.x)
		max_point.y = maxf(max_point.y, point.z)
	
	var points_size: Vector2 = max_point - min_point
	
	_surface_tool.clear()
	_surface_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_surface_tool.set_material(STUtilsMaterials.get_modulated_material(top_material, top_modulate))
	_surface_tool.set_color(top_modulate)
	
	for j: int in data.grid_resolution_z:
		for i: int in data.grid_resolution_x:
			var i0: int = j * columns + i
			var i1: int = (j + 1) * columns + i
			var i2: int = (j + 1) * columns + i + 1
			var i3: int = j * columns + i + 1
			
			var v0: Vector3 = _grid_points[i0]
			var v1: Vector3 = _grid_points[i1]
			var v2: Vector3 = _grid_points[i2]
			var v3: Vector3 = _grid_points[i3]
			
			var uv0: Vector2 = STUtilsMaterials.get_rotated_uv(
				Vector2(v0.x, v0.z),
				min_point,
				points_size.x,
				points_size.y,
				top_tile_horizontal,
				top_tile_vertical,
				top_texture_direction,
				top_rotation,
				)
			var uv1: Vector2 = STUtilsMaterials.get_rotated_uv(
				Vector2(v1.x, v1.z),
				min_point,
				points_size.x,
				points_size.y,
				top_tile_horizontal,
				top_tile_vertical,
				top_texture_direction,
				top_rotation,
				)
			var uv2: Vector2 = STUtilsMaterials.get_rotated_uv(
				Vector2(v2.x, v2.z),
				min_point,
				points_size.x,
				points_size.y,
				top_tile_horizontal,
				top_tile_vertical,
				top_texture_direction,
				top_rotation,
				)
			var uv3: Vector2 = STUtilsMaterials.get_rotated_uv(
				Vector2(v3.x, v3.z),
				min_point,
				points_size.x,
				points_size.y,
				top_tile_horizontal,
				top_tile_vertical, top_texture_direction,
				top_rotation,
				)
			
			STUtilsMesh.add_quad(
				_surface_tool,
				uv0, v0,
				uv1, v1,
				uv2, v2,
				uv3, v3,
				is_reversed,
				top_modulate,
				Vector2(_grid_elevations[i0], 0.0),
				Vector2(_grid_elevations[i1], 0.0),
				Vector2(_grid_elevations[i2], 0.0),
				Vector2(_grid_elevations[i3], 0.0),
				)
	
	STUtilsMesh.finish_surface(_surface_tool, _array_mesh)


func _get_blend_material() -> ShaderMaterial:
	var layers: Array[STTerrainBlendLayer] = materials.get_top_blend_layers()
	var layer_count: int = mini(layers.size(), STTerrainData.MAX_BLEND_LAYERS)
	
	if layers.size() > STTerrainData.MAX_BLEND_LAYERS:
		push_warning(
			ShaperTech.ERROR_TERRAIN_BLEND_LAYERS_EXCEEDED % [NAME, STTerrainData.MAX_BLEND_LAYERS]
			)
	
	if not is_instance_valid(_blend_material):
		_blend_material = ShaderMaterial.new()
		_blend_material.shader = ShaperTech.SHADER_TERRAIN_BLEND
	
	var fallback_texture: ImageTexture = STUtilsMaterials.get_blend_fallback_texture()
	var textures: Array = []
	var thresholds: PackedFloat32Array = PackedFloat32Array()
	var tile_scales: Array = []
	
	for index: int in STTerrainData.MAX_BLEND_LAYERS:
		var layer: STTerrainBlendLayer = layers[index] if index < layer_count else null
		var layer_texture: Texture2D = layer.texture if layer != null else null
		
		textures.append(layer_texture if layer_texture != null else fallback_texture)
		thresholds.append(layer.height_threshold if layer != null else 0.0)
		tile_scales.append(layer.tile_scale if layer != null else Vector2.ONE)
	
	_blend_material.set_shader_parameter(
		ShaperTech.SHADER_PARAM_TERRAIN_BLEND_TEXTURES, textures
		)
	_blend_material.set_shader_parameter(
		ShaperTech.SHADER_PARAM_TERRAIN_BLEND_THRESHOLDS, thresholds
		)
	_blend_material.set_shader_parameter(
		ShaperTech.SHADER_PARAM_TERRAIN_BLEND_TILE_SCALES, tile_scales
		)
	_blend_material.set_shader_parameter(
		ShaperTech.SHADER_PARAM_TERRAIN_BLEND_LAYER_COUNT, layer_count
		)
	_blend_material.set_shader_parameter(
		ShaperTech.SHADER_PARAM_TERRAIN_BLEND_SMOOTHNESS, materials.get_top_blend_smoothness()
		)
	
	return _blend_material


func _update_mesh() -> void:
	_mesh.mesh = _array_mesh
	_mesh.position.y = 0.0
	_mesh.visible = is_visible_in_tree() if data.geometry_sync_visibility else true


func _update_collision() -> void:
	STUtilsNodes.update_collision(
		_mesh,
		data.collision_enabled and (not _is_editor or data.collision_enabled_in_editor),
		data.collision_layer,
		data.collision_mask,
		materials.surface_profile,
		)


func _set_data(arg: STTerrainData) -> void:
	data = STTerrainData.new() if arg == null else arg


func _set_materials(arg: STTerrainMaterials) -> void:
	materials = STTerrainMaterials.new() if arg == null else arg


func _to_string() -> String:
	return "%s(resolution: %dx%d, scale: %.2f)" % [
		NAME,
		data.grid_resolution_x if data != null else 0,
		data.grid_resolution_z if data != null else 0,
		data.geometry_scale if data != null else ShaperTech.DEFAULT_GEOMETRY_SCALE,
		]
#endregion
