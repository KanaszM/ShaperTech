@icon("../resources/icons/st_utils.svg")
@tool
class_name STUtils extends RefCounted

#region Static Methods
static func has_container_ancestor(origin: Node) -> bool:
	return STUtilsHierarchy.has_container_ancestor(origin)


static func get_container_height_offset(origin: Node) -> float:
	return STUtilsHierarchy.get_container_height_offset(origin)


static func get_container_modulate(origin: Node) -> Color:
	return STUtilsHierarchy.get_container_modulate(origin)


static func get_parent_origin(
	origin: Node2D,
	parent: Node,
	sync_position: bool,
	geometry_scale: float,
	) -> Vector2:
		return STUtilsHierarchy.get_parent_origin(origin, parent, sync_position, geometry_scale)


static func add_generated_node(
	origin: Node,
	parent: Node,
	save_in_editor: bool,
	deferred: bool,
	) -> void:
		STUtilsNodes.add_generated_node(origin, parent, save_in_editor, deferred)


static func update_collision(
	origin: MeshInstance3D,
	enabled: bool,
	layer_value: int,
	mask_value: int,
	save_in_editor: bool,
	deferred: bool,
	) -> void:
		STUtilsNodes.update_collision(
			origin, enabled, layer_value, mask_value, save_in_editor, deferred
			)


static func add_generated_collision_node(
	collision_body: StaticBody3D,
	collision_shape: CollisionShape3D,
	parent: Node,
	save_in_editor: bool,
	deferred: bool,
	) -> void:
		STUtilsNodes.add_generated_collision_node(
			collision_body, collision_shape, parent, save_in_editor, deferred
			)


static func update_mesh_node(
	origin: Node2D,
	parent: Node,
	mesh: STMesh,
	save_in_editor: bool,
	deferred: bool,
	) -> STMesh:
		return STUtilsNodes.update_mesh_node(origin, parent, mesh, save_in_editor, deferred)


static func update_timer_node(
	origin: Node2D,
	parent: Node,
	timer: STTimer,
	build_mode: ShaperTech.BuildMode,
	interval: float,
	save_in_editor: bool,
	deferred: bool,
	) -> STTimer:
		return STUtilsNodes.update_timer_node(
			origin, parent, timer, build_mode, interval, save_in_editor, deferred
			)


static func get_material(type: ShaperTech.MaterialType, material: Material) -> Material:
	return STUtilsMaterials.get_material(type, material)


static func get_modulated_material(material: Material, modulate: Color) -> Material:
	return STUtilsMaterials.get_modulated_material(material, modulate)


static func get_reverse_faces(mode: ShaperTech.MaterialReverseFacesMode) -> bool:
	return STUtilsMaterials.get_reverse_faces(mode)


static func get_polygon_reverse_faces(
	mode: ShaperTech.MaterialReverseFacesMode,
	points: PackedVector2Array,
	indices: PackedInt32Array,
	) -> bool:
		return STUtilsMaterials.get_polygon_reverse_faces(mode, points, indices)


static func get_uv(
	point: Vector2,
	origin: Vector2,
	width_value: float,
	height_value: float,
	tile_horizontal: bool,
	tile_vertical: bool,
	texture_direction: Vector2,
	) -> Vector2:
		return STUtilsMaterials.get_uv(
			point,
			origin,
			width_value,
			height_value,
			tile_horizontal,
			tile_vertical,
			texture_direction
			)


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
		return STUtilsMaterials.get_rotated_uv(
			point,
			origin,
			width_value,
			height_value,
			tile_horizontal,
			tile_vertical,
			texture_direction,
			rotation_degrees
			)


static func rotate_uv(uv_coord: Vector2, angle_degrees: float) -> Vector2:
	return STUtilsMaterials.rotate_uv(uv_coord, angle_degrees)


static func add_triangle(
	st: SurfaceTool,
	uv0: Vector2, v0: Vector3,
	uv1: Vector2, v1: Vector3,
	uv2: Vector2, v2: Vector3,
	reverse_faces: bool,
	modulate: Color = Color.WHITE,
	) -> void:
		STUtilsMesh.add_triangle(st, uv0, v0, uv1, v1, uv2, v2, reverse_faces, modulate)


static func finish_surface(surface_tool: SurfaceTool, array_mesh: ArrayMesh) -> void:
	STUtilsMesh.finish_surface(surface_tool, array_mesh)


static func add_quad(
	surface_tool: SurfaceTool,
	uv0: Vector2, v0: Vector3,
	uv1: Vector2, v1: Vector3,
	uv2: Vector2, v2: Vector3,
	uv3: Vector2, v3: Vector3,
	reverse_faces: bool,
	modulate: Color = Color.WHITE,
	) -> void:
		STUtilsMesh.add_quad(
			surface_tool, uv0, v0, uv1, v1, uv2, v2, uv3, v3, reverse_faces, modulate
			)


static func get_triangle_area(p0: Vector2, p1: Vector2, p2: Vector2) -> float:
	return STUtilsPolygon.get_triangle_area(p0, p1, p2)


static func get_triangle_point(p0: Vector2, p1: Vector2, p2: Vector2) -> Vector2:
	return STUtilsPolygon.get_triangle_point(p0, p1, p2)


static func get_random_polygon_point(points: PackedVector2Array) -> Vector2:
	return STUtilsPolygon.get_random_polygon_point(points)


static func get_offsetted_polygon(
	points: PackedVector2Array,
	expand: bool,
	distance: float,
	join_type: Geometry2D.PolyJoinType,
	) -> PackedVector2Array:
		return STUtilsPolygon.get_offsetted_polygon(points, expand, distance, join_type)


static func get_flipped_polygon(
	points: PackedVector2Array,
	horizontally: bool,
	) -> PackedVector2Array:
		return STUtilsPolygon.get_flipped_polygon(points, horizontally)


static func get_circle_points(
	center: Vector2,
	radius: float,
	angle_to: float,
	angle_from: float,
	detail: int,
	) -> PackedVector2Array:
		return STUtilsPresets.get_circle_points(center, radius, angle_to, angle_from, detail)


static func get_rectangle_points(
	center: Vector2,
	size: Vector2,
	corner_radius: float,
	corner_segments: int,
	) -> PackedVector2Array:
		return STUtilsPresets.get_rectangle_points(center, size, corner_radius, corner_segments)


static func get_torus_points(
	center: Vector2,
	radius: float,
	thickness: float,
	detail: int,
	) -> PackedVector2Array:
		return STUtilsPresets.get_torus_points(center, radius, thickness, detail)
#endregion
