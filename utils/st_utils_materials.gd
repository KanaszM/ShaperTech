@tool
class_name STUtilsMaterials extends RefCounted

#region Private Static Variables
static var _blend_fallback_texture: ImageTexture
#endregion

#region Static Methods
static func get_material(type: ShaperTech.MaterialType, material: Material) -> Material:
	match type:
		ShaperTech.MaterialType.SOLID:
			return ShaperTech.DEFAULT_MATERIAL_SOLID if material == null else material
		
		ShaperTech.MaterialType.TRANSPARENT:
			return ShaperTech.DEFAULT_MATERIAL_TRANSPARENT
	
	return null


static func get_modulated_material(material: Material, modulate: Color) -> Material:
	if material == null or modulate == Color.WHITE or not (material is BaseMaterial3D):
		return material
	
	var modulated_material: BaseMaterial3D = material.duplicate() as BaseMaterial3D
	
	modulated_material.vertex_color_use_as_albedo = true
	
	return modulated_material


static func get_reverse_faces(mode: ShaperTech.MaterialReverseFacesMode) -> bool:
	return mode == ShaperTech.MaterialReverseFacesMode.ENABLED


static func get_polygon_reverse_faces(
	mode: ShaperTech.MaterialReverseFacesMode,
	points: PackedVector2Array,
	indices: PackedInt32Array,
	) -> bool:
		if mode != ShaperTech.MaterialReverseFacesMode.AUTOMATIC:
			return get_reverse_faces(mode)
		
		if indices.size() < ShaperTech.TRIANGLE_INDEX_COUNT:
			return false
		
		var p0: Vector2 = points[indices[0]]
		var p1: Vector2 = points[indices[1]]
		var p2: Vector2 = points[indices[2]]
		
		return (p1 - p0).cross(p2 - p0) < 0.0


static func get_uv(
	point: Vector2,
	origin: Vector2,
	width_value: float,
	height_value: float,
	tile_horizontal: bool,
	tile_vertical: bool,
	texture_direction: Vector2,
	) -> Vector2:
		var direction: Vector2 = texture_direction
		
		if direction.length_squared() < ShaperTech.MIN_DIRECTION_LENGTH:
			direction = Vector2.RIGHT
		
		direction = direction.normalized()
		
		var perpendicular: Vector2 = Vector2(-direction.y, direction.x)
		var local_point: Vector2 = point - origin
		var result: Vector2 = Vector2(local_point.dot(direction), local_point.dot(perpendicular))
		
		if not tile_horizontal:
			var projected_width: float = (
				absf(width_value * direction.x) + absf(height_value * direction.y)
				)
			
			result.x = result.x / projected_width if not is_zero_approx(projected_width) else 0.0
		
		if not tile_vertical:
			var projected_height: float = (
				absf(width_value * perpendicular.x) + absf(height_value * perpendicular.y)
				)
			
			result.y = result.y / projected_height if not is_zero_approx(projected_height) else 0.0
		
		return result


static func get_rotated_uv(
	point: Vector2,
	origin: Vector2,
	width_value: float,
	height_value: float,
	tile_horizontal: bool,
	tile_vertical: bool,
	texture_direction: Vector2,
	rotation_degrees: float,
	) -> Vector2:
		var uv: Vector2 = get_uv(
			point,
			origin,
			width_value,
			height_value,
			tile_horizontal,
			tile_vertical,
			texture_direction
			)
		
		return rotate_uv(uv, rotation_degrees)


static func rotate_uv(uv_coord: Vector2, angle_degrees: float) -> Vector2:
	return uv_coord.rotated(deg_to_rad(angle_degrees))


static func get_blend_fallback_texture() -> ImageTexture:
	if not is_instance_valid(_blend_fallback_texture):
		var image: Image = Image.create(1, 1, false, Image.FORMAT_RGB8)
		
		image.fill(Color.WHITE)
		_blend_fallback_texture = ImageTexture.create_from_image(image)
	
	return _blend_fallback_texture
#endregion
