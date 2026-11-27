@tool
class_name STUtilsPolygon extends RefCounted

#region Static Methods
static func get_triangle_area(p0: Vector2, p1: Vector2, p2: Vector2) -> float:
	return absf((p2 - p0).cross(p1 - p0)) / 2.0


static func get_triangle_point(p0: Vector2, p1: Vector2, p2: Vector2) -> Vector2:
	return p0 + sqrt(randf()) * (-p0 + p1 + randf() * (p2 - p1))


static func get_random_polygon_point(points: PackedVector2Array) -> Vector2:
	var indices: PackedInt32Array = Geometry2D.triangulate_polygon(points)
	var areas: PackedFloat64Array
	var total_area: float = 0.0
	
	for triangle_idx: int in range(0, indices.size(), ShaperTech.TRIANGLE_INDEX_COUNT):
		total_area += get_triangle_area(
			points[indices[triangle_idx]],
			points[indices[triangle_idx + 1]],
			points[indices[triangle_idx + 2]]
			)
		areas.append(total_area)
	
	if total_area <= 0.0:
		return Vector2.ZERO
	
	var triangle: int = (
		mini(areas.bsearch(randf() * total_area), areas.size() - 1) * ShaperTech.TRIANGLE_INDEX_COUNT
		)
	
	return get_triangle_point(
		points[indices[triangle]],
		points[indices[triangle + 1]],
		points[indices[triangle + 2]]
		)


static func get_offsetted_polygon(
	points: PackedVector2Array, expand: bool, distance: float, join_type: Geometry2D.PolyJoinType
	) -> PackedVector2Array:
		if points.is_empty():
			return PackedVector2Array()
		
		var results: Array[PackedVector2Array] = Geometry2D.offset_polygon(
			points, absf(distance) if expand else -absf(distance), join_type
			)
		
		return PackedVector2Array() if results.is_empty() else results[0]


static func get_flipped_polygon(
	points: PackedVector2Array, horizontally: bool
	) -> PackedVector2Array:
		if points.is_empty():
			return PackedVector2Array()
		
		var result: PackedVector2Array = points.duplicate()
		var min_vertex: float = result[0].x if horizontally else result[0].y
		var max_vertex: float = min_vertex
		
		for point: Vector2 in result:
			min_vertex = minf(min_vertex, point.x if horizontally else point.y)
			max_vertex = maxf(max_vertex, point.x if horizontally else point.y)
		
		for point_idx: int in result.size():
			if horizontally:
				result[point_idx].x = min_vertex + max_vertex - result[point_idx].x
			
			else:
				result[point_idx].y = min_vertex + max_vertex - result[point_idx].y
		
		return result
#endregion
