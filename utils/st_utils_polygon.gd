@tool
class_name STUtilsPolygon extends RefCounted

#region Static Methods
static func get_triangle_area(p0: Vector2, p1: Vector2, p2: Vector2) -> float:
	return absf((p2 - p0).cross(p1 - p0)) / 2.0


static func get_triangle_point(
	p0: Vector2, p1: Vector2, p2: Vector2, rng: RandomNumberGenerator = null
	) -> Vector2:
		var random_a: float = rng.randf() if rng != null else randf()
		var random_b: float = rng.randf() if rng != null else randf()
		
		return p0 + sqrt(random_a) * (-p0 + p1 + random_b * (p2 - p1))


static func get_random_polygon_point(
	points: PackedVector2Array, rng: RandomNumberGenerator = null
	) -> Vector2:
		var indices: PackedInt32Array = Geometry2D.triangulate_polygon(points)
		var areas: PackedFloat64Array
		var total_area: float = 0.0
		
		for triangle_idx: int in range(0, indices.size(), ShaperTech.COUNT_TRIANGLE_INDEX):
			total_area += get_triangle_area(
				points[indices[triangle_idx]],
				points[indices[triangle_idx + 1]],
				points[indices[triangle_idx + 2]]
				)
			areas.append(total_area)
		
		if total_area <= 0.0:
			return Vector2.ZERO
		
		var sample: float = rng.randf() if rng != null else randf()
		var triangle: int = (
			mini(areas.bsearch(sample * total_area), areas.size() - 1)
			* ShaperTech.COUNT_TRIANGLE_INDEX
			)
		
		return get_triangle_point(
			points[indices[triangle]],
			points[indices[triangle + 1]],
			points[indices[triangle + 2]],
			rng
			)


static func get_offsetted_polygon(
	points: PackedVector2Array, expand: bool, distance: float
	) -> PackedVector2Array:
		var size: int = points.size()
		
		if size < ShaperTech.MIN_POLYGON_POINTS:
			return PackedVector2Array()
		
		var result: PackedVector2Array = points.duplicate()
		var delta: float = absf(distance) if expand else -absf(distance)
		
		for index: int in size:
			result[index] += get_vertex_normal(points, index) * delta
		
		return result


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


static func get_polygon_centroid_2d(points: PackedVector2Array) -> Vector2:
	var centroid: Vector2 = Vector2.ZERO
	
	if points.is_empty():
		return centroid
	
	for point: Vector2 in points:
		centroid += point
	
	return centroid / points.size()


static func get_polygon_centroid_3d(points: PackedVector3Array) -> Vector3:
	var centroid: Vector3 = Vector3.ZERO
	
	if points.is_empty():
		return centroid
	
	for point: Vector3 in points:
		centroid += point
	
	return centroid / points.size()


static func get_vertex_normal(points: PackedVector2Array, index: int) -> Vector2:
	var size: int = points.size()
	
	if size < ShaperTech.MIN_POLYGON_POINTS:
		return Vector2.ZERO
	
	var previous_point: Vector2 = points[(index - 1 + size) % size]
	var next_point: Vector2 = points[(index + 1) % size]
	var edge_in: Vector2 = (points[index] - previous_point).normalized()
	var edge_out: Vector2 = (next_point - points[index]).normalized()
	var normal: Vector2 = Vector2(edge_in.y, -edge_in.x) + Vector2(edge_out.y, -edge_out.x)
	
	if normal.is_zero_approx():
		return Vector2.ZERO
	
	normal = normal.normalized()
	
	if normal.dot(points[index] - get_polygon_centroid_2d(points)) < 0.0:
		normal = -normal
	
	return normal


static func get_jittered_polygon(
	points: PackedVector2Array, min_delta: float, max_delta: float, noise_seed: int
	) -> PackedVector2Array:
		var size: int = points.size()
		
		if size < ShaperTech.MIN_POLYGON_POINTS:
			return PackedVector2Array()
		
		var result: PackedVector2Array = points.duplicate()
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		
		rng.seed = noise_seed
		
		for index: int in size:
			var delta: float = rng.randf_range(min_delta, max_delta)
			
			result[index] += get_vertex_normal(points, index) * delta
		
		return result


static func get_merged_polygon(
	points_a: PackedVector2Array, points_b: PackedVector2Array
	) -> PackedVector2Array:
		if points_a.is_empty():
			return points_b
		
		if points_b.is_empty():
			return points_a
		
		var results: Array[PackedVector2Array] = Geometry2D.merge_polygons(points_a, points_b)
		
		return points_a if results.is_empty() else results[0]


static func get_clipped_polygon(
	subject_points: PackedVector2Array, clip_points: PackedVector2Array
	) -> PackedVector2Array:
		if subject_points.is_empty() or clip_points.is_empty():
			return subject_points
		
		var results: Array[PackedVector2Array] = Geometry2D.clip_polygons(
			subject_points, clip_points
			)
		
		return PackedVector2Array() if results.is_empty() else results[0]


static func get_subdivided_polygon(points: PackedVector2Array) -> PackedVector2Array:
	var size: int = points.size()
	
	if size < ShaperTech.MIN_POLYGON_POINTS:
		return PackedVector2Array()
	
	var result: PackedVector2Array
	
	for index: int in size:
		var next_point: Vector2 = points[(index + 1) % size]
		
		result.append(points[index])
		result.append(points[index].lerp(next_point, 0.5))
	
	return result
#endregion
