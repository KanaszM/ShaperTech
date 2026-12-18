@icon("../resources/icons/st_ico_area.svg")
@tool
class_name STArea extends Area3D

#region Constants
const NAME: StringName = &"STArea"
#endregion

#region Exports
@export_storage var shaper: Node2D
#endregion

#region Private Methods
var _collision_shape: CollisionShape3D

var _convex_shape: ConvexPolygonShape3D
var _convex_shape_centroid: Vector3
var _convex_shape_centroid_is_calculated: bool
#endregion

#region Public Methods
func get_collision_shape() -> CollisionShape3D:
	if _collision_shape != null:
		return _collision_shape
	
	for child: Node in get_children():
		if child is CollisionShape3D:
			var collision_shape := child as CollisionShape3D
			
			_collision_shape = collision_shape
			
			return child as CollisionShape3D
	
	return null


func get_convex_shape() -> ConvexPolygonShape3D:
	if _convex_shape != null:
		return _convex_shape
	
	var collision_shape: CollisionShape3D = get_collision_shape()
	
	if collision_shape != null and collision_shape.shape is ConvexPolygonShape3D:
		var convex_shape := collision_shape.shape as ConvexPolygonShape3D
		
		_convex_shape = convex_shape
		
		return convex_shape
	
	return null


func get_convex_shape_centroid() -> Vector3:
	if _convex_shape_centroid_is_calculated:
		return _convex_shape_centroid
	
	_convex_shape_centroid = (
		global_transform * STUtilsPolygon.get_polygon_centroid_3d(get_convex_shape().points)
		)
	_convex_shape_centroid_is_calculated = true
	
	return _convex_shape_centroid
#endregion

#region Private Methods
func _to_string() -> String:
	return "%s(shaper: %s)" % [NAME, str(shaper.name) if shaper != null else "<none>"]
#endregion
