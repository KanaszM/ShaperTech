@tool
class_name STUtilsPresets extends RefCounted

#region Static Methods
static func get_circle_points(
	center: Vector2, radius: float, angle_to: float, angle_from: float, detail: int
	) -> PackedVector2Array:
		var points: PackedVector2Array
		
		if radius <= 0.0 or detail < ShaperTech.MIN_POLYGON_POINTS:
			return points
		
		if angle_to != TAU:
			points.append(center)
		
		var start: float = angle_from - (PI / 2.0)
		var end: float = (angle_to - angle_from) / float(detail)
		
		for detail_idx: int in range(detail + 1):
			var angle_point: float = start + float(detail_idx) * end
			var point: Vector2 = center + Vector2(cos(angle_point), sin(angle_point)) * radius
			
			if point.distance_to(center) > ShaperTech.MIN_DISTANCE_LENGTH:
				points.push_back(point)
		
		return points


static func get_rectangle_points(
	center: Vector2, size: Vector2, corner_radius: float, corner_segments: int
	) -> PackedVector2Array:
		var points: PackedVector2Array
		
		if size.x <= 0.0 or size.y <= 0.0:
			return points
		
		var half_size: Vector2 = size / 2.0
		
		if corner_radius > 0.0:
			corner_segments = maxi(1, corner_segments)
			
			var corner_limit: float = clampf(corner_radius, 0.0, minf(half_size.x, half_size.y))
			var corner_centers: PackedVector2Array = PackedVector2Array([
				Vector2(-half_size.x + corner_limit, -half_size.y + corner_limit),
				Vector2(half_size.x - corner_limit, -half_size.y + corner_limit),
				Vector2(half_size.x - corner_limit, half_size.y - corner_limit),
				Vector2(-half_size.x + corner_limit, half_size.y - corner_limit),
				])
			var corner_ranges_start: PackedFloat32Array = PackedFloat32Array([
				PI, PI * 1.5, 0.0, PI / 2.0,
				])
			var corner_ranges_end: PackedFloat32Array = PackedFloat32Array([
				PI * 1.5, PI * 2.0, PI / 2.0, PI,
				])
			
			for corner_idx: int in 4:
				var corner_range: Vector2 = Vector2(
					corner_ranges_start[corner_idx],
					corner_ranges_end[corner_idx]
					)
				var corner_center: Vector2 = corner_centers[corner_idx]
				
				for segment_idx: int in range(corner_segments + 1):
					var x: float = float(segment_idx) / float(corner_segments)
					var y: float = lerpf(corner_range.x, corner_range.y, x)
					var z: Vector2 = corner_center + Vector2(cos(y), sin(y)) * corner_limit
					
					points.append(center + z)
		
		else:
			points.append_array([
				center + Vector2(-half_size.x, -half_size.y),
				center + Vector2(half_size.x, -half_size.y),
				center + Vector2(half_size.x, half_size.y),
				center + Vector2(-half_size.x, half_size.y),
				])
		
		return points


static func get_torus_points(
	center: Vector2, radius: float, thickness: float, detail: int
	) -> PackedVector2Array:
		var points: PackedVector2Array
		
		if radius <= 0.0 or thickness <= 0.0 or detail < ShaperTech.MIN_POLYGON_POINTS:
			return points
		
		var outer_radius: float = radius + thickness
		var inner_radius: float = radius - thickness
		
		if inner_radius <= 0.0:
			return points
		
		for detail_idx: int in range(detail + 1):
			var x: float = float(detail_idx) / float(detail)
			var angle: float = x * TAU - (PI / 2.0)
			
			points.append(center + Vector2(cos(angle), sin(angle)) * outer_radius)
		
		for detail_idx: int in range(detail, -1, -1):
			var x: float = float(detail_idx) / float(detail)
			var angle: float = x * TAU - (PI / 2.0)
			
			points.append(center + Vector2(cos(angle), sin(angle)) * inner_radius)
		
		return points


static func get_blob_points(
	center: Vector2,
	radius: float,
	radius_variance: float,
	detail: int,
	noise_frequency: float,
	noise_seed: int
	) -> PackedVector2Array:
		var points: PackedVector2Array
		
		if radius <= 0.0 or detail < ShaperTech.MIN_POLYGON_POINTS:
			return points
		
		var noise: FastNoiseLite = FastNoiseLite.new()
		
		noise.seed = noise_seed
		noise.frequency = noise_frequency
		
		for detail_idx: int in detail:
			var angle: float = TAU * float(detail_idx) / float(detail)
			var sample: float = noise.get_noise_2d(cos(angle) * radius, sin(angle) * radius)
			var point_radius: float = maxf(0.0, radius + sample * radius_variance)
			
			points.append(center + Vector2(cos(angle), sin(angle)) * point_radius)
		
		return points
#endregion
