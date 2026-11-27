@icon("resources/icons/st_marker.svg")
@tool
class_name STMarker extends Node2D

#region Constants
const NAME: String = "STMarker"
#endregion

#region Exports
@export var height: float: set = _set_height

@export_group("Parent", "parent_")
@export var parent_custom_node: Node
@export var parent_sync_position: bool = true

@export_range(
	ShaperTech.MIN_GEOMETRY_SCALE, ShaperTech.MAX_GEOMETRY_SCALE, ShaperTech.MIN_GEOMETRY_SCALE,
	"or_greater"
	) var geometry_scale: float = ShaperTech.DEFAULT_GEOMETRY_SCALE
#endregion

#region Private Variables
var _is_editor: bool
#endregion

#region Public Methods
func get_transform_3d() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, get_rotation_3d()), get_position_3d())


func get_position_3d() -> Vector3:
	var parent: Node = self if parent_custom_node == null else parent_custom_node
	var origin: Vector2 = STUtilsHierarchy.get_parent_origin(
		self, parent, parent_sync_position, geometry_scale
		)
	
	return Vector3(
		origin.x / geometry_scale,
		height + STUtilsHierarchy.get_container_height_offset(self),
		origin.y / geometry_scale,
		)


func get_rotation_3d() -> float:
	return -(rotation + STUtilsHierarchy.get_container_rotation(self))
#endregion

#region Private Methods
func _ready() -> void:
	_is_editor = Engine.is_editor_hint()


func _draw() -> void:
	if not _is_editor:
		return
	
	var arrow_length: float = ShaperTech.DEFAULT_MARKER_ARROW_LENGTH
	var arrow_tip: Vector2 = Vector2.RIGHT * arrow_length
	var arrow_head_a: Vector2 = arrow_tip + (
		Vector2.LEFT.rotated(-ShaperTech.MARKER_ARROW_HEAD_ANGLE)
		* (arrow_length * ShaperTech.MARKER_ARROW_HEAD_LENGTH_RATIO)
		)
	var arrow_head_b: Vector2 = arrow_tip + (
		Vector2.LEFT.rotated(ShaperTech.MARKER_ARROW_HEAD_ANGLE)
		* (arrow_length * ShaperTech.MARKER_ARROW_HEAD_LENGTH_RATIO)
		)
	
	draw_circle(Vector2.ZERO, ShaperTech.MARKER_ORIGIN_DOT_RADIUS, ShaperTech.MARKER_COLOR_ORIGIN)
	draw_line(
		Vector2.ZERO, arrow_tip, ShaperTech.MARKER_COLOR_DIRECTION, ShaperTech.MARKER_LINE_WIDTH
		)
	draw_line(
		arrow_tip, arrow_head_a, ShaperTech.MARKER_COLOR_DIRECTION, ShaperTech.MARKER_LINE_WIDTH
		)
	draw_line(
		arrow_tip, arrow_head_b, ShaperTech.MARKER_COLOR_DIRECTION, ShaperTech.MARKER_LINE_WIDTH
		)
	
	var height_tip_local: Vector2 = Vector2.UP * height * ShaperTech.DEFAULT_MARKER_HEIGHT_SCALE
	var height_tip: Vector2 = height_tip_local.rotated(-rotation)
	
	draw_line(
		Vector2.ZERO, height_tip, ShaperTech.MARKER_COLOR_HEIGHT, ShaperTech.MARKER_LINE_WIDTH
		)
	draw_string(
		ThemeDB.fallback_font,
		height_tip + ShaperTech.MARKER_LABEL_OFFSET,
		ShaperTech.MARKER_HEIGHT_LABEL_FORMAT % height,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		ThemeDB.fallback_font_size,
		ShaperTech.MARKER_COLOR_HEIGHT,
		)


func _set_height(arg: float) -> void:
	height = arg
	queue_redraw()


func _to_string() -> String:
	return "%s(height: %.2f, scale: %.2f)" % [NAME, height, geometry_scale]
#endregion
