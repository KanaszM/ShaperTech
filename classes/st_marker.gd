@icon("../resources/icons/st_ico_marker.svg")
@tool
class_name STMarker extends Node2D

#region Constants
const NAME: StringName = &"STMarker"

const Z_INDEX: int = 1

const DEFAULT_ARROW_LENGTH: float = 24.0
const DEFAULT_HEIGHT_SCALE: float = 16.0

const ORIGIN_DOT_RADIUS: float = 3.0
const LINE_WIDTH: float = 1.5
const LABEL_OFFSET: Vector2 = Vector2(4.0, 0.0)
const HEIGHT_LABEL_FORMAT: String = "%.2f"

const ARROW_HEAD_ANGLE: float = 0.5
const ARROW_HEAD_LENGTH_RATIO: float = 0.25

const COLOR_ORIGIN: Color = Color("8eefda")
const COLOR_DIRECTION: Color = Color("8da5f3")
const COLOR_HEIGHT: Color = Color("d4dcfc")
#endregion

#region Exports
@export_tool_button("Build", ShaperTech.ICON_TOOL_BUILD) var tool_call_build: Callable = build
@export var height: float: set = _set_height

@export_group("Parent", "parent_")
@export var parent_custom_node: Node
@export var parent_sync_position: bool = true

@export_range(
	ShaperTech.BOUNDS_GEOMETRY_SCALE.x,
	ShaperTech.BOUNDS_GEOMETRY_SCALE.y,
	ShaperTech.BOUNDS_GEOMETRY_SCALE.z,
	"or_greater"
	) var geometry_scale: float = ShaperTech.DEFAULT_GEOMETRY_SCALE

@export_group("ID", "id_")
@export var id_index: int
#endregion

#region Private Variables
var _is_editor: bool
var _indicator: MeshInstance3D
#endregion

#region Public Methods
static func get_all_nodes() -> Array[STMarker]:
	return Array(
		STUtilsNodes.get_nodes_in_group(NAME), TYPE_OBJECT, &"Node2D", STMarker
		) as Array[STMarker]


static func get_all_nodes_by_index(index: int) -> Array[STMarker]:
	return get_all_nodes().filter(
		func(node: STMarker) -> bool: return node.id_index == index
		)


func build() -> void:
	if not _is_editor:
		return
	
	_update_indicator()
	queue_redraw()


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
	add_to_group(NAME)
	_is_editor = Engine.is_editor_hint()
	z_index = Z_INDEX


func _draw() -> void:
	if not _is_editor:
		return
	
	var arrow_length: float = DEFAULT_ARROW_LENGTH
	var arrow_tip: Vector2 = Vector2.UP * arrow_length
	var arrow_head_a: Vector2 = arrow_tip + (
		Vector2.DOWN.rotated(-ARROW_HEAD_ANGLE)
		* (arrow_length * ARROW_HEAD_LENGTH_RATIO)
		)
	var arrow_head_b: Vector2 = arrow_tip + (
		Vector2.DOWN.rotated(ARROW_HEAD_ANGLE)
		* (arrow_length * ARROW_HEAD_LENGTH_RATIO)
		)
	
	draw_circle(Vector2.ZERO, ORIGIN_DOT_RADIUS, COLOR_ORIGIN)
	draw_line(
		Vector2.ZERO, arrow_tip, COLOR_DIRECTION, LINE_WIDTH
		)
	draw_line(
		arrow_tip, arrow_head_a, COLOR_DIRECTION, LINE_WIDTH
		)
	draw_line(
		arrow_tip, arrow_head_b, COLOR_DIRECTION, LINE_WIDTH
		)
	
	var height_tip_local: Vector2 = Vector2.UP * height * DEFAULT_HEIGHT_SCALE
	var height_tip: Vector2 = height_tip_local.rotated(-rotation)
	
	draw_line(
		Vector2.ZERO, height_tip, COLOR_HEIGHT, LINE_WIDTH
		)
	draw_string(
		ThemeDB.fallback_font,
		height_tip + LABEL_OFFSET,
		HEIGHT_LABEL_FORMAT % height,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		ThemeDB.fallback_font_size,
		COLOR_HEIGHT,
		)


func _set_height(arg: float) -> void:
	height = arg
	queue_redraw()


func _update_indicator() -> void:
	if not is_instance_valid(_indicator):
		_indicator = MeshInstance3D.new()
		STUtilsNodes.add_generated_node(_indicator, self)
	
	_indicator.mesh = _get_indicator_mesh()
	_indicator.global_transform = get_transform_3d()


func _get_indicator_mesh() -> ArrayMesh:
	var array_mesh: ArrayMesh = ArrayMesh.new()
	var surface_tool: SurfaceTool = SurfaceTool.new()
	var arrow_length: float = DEFAULT_ARROW_LENGTH / geometry_scale
	var origin_radius: float = ORIGIN_DOT_RADIUS / geometry_scale
	var arrow_tip: Vector3 = Vector3.RIGHT * arrow_length
	var arrow_head_a: Vector3 = arrow_tip + (
		Vector3.LEFT.rotated(Vector3.UP, -ARROW_HEAD_ANGLE)
		* (arrow_length * ARROW_HEAD_LENGTH_RATIO)
		)
	var arrow_head_b: Vector3 = arrow_tip + (
		Vector3.LEFT.rotated(Vector3.UP, ARROW_HEAD_ANGLE)
		* (arrow_length * ARROW_HEAD_LENGTH_RATIO)
		)
	
	surface_tool.begin(Mesh.PRIMITIVE_LINES)
	surface_tool.set_material(_get_indicator_material())
	
	surface_tool.set_color(COLOR_ORIGIN)
	surface_tool.add_vertex(Vector3.LEFT * origin_radius)
	surface_tool.add_vertex(Vector3.RIGHT * origin_radius)
	surface_tool.add_vertex(Vector3.FORWARD * origin_radius)
	surface_tool.add_vertex(Vector3.BACK * origin_radius)
	
	surface_tool.set_color(COLOR_DIRECTION)
	surface_tool.add_vertex(Vector3.ZERO)
	surface_tool.add_vertex(arrow_tip)
	surface_tool.add_vertex(arrow_tip)
	surface_tool.add_vertex(arrow_head_a)
	surface_tool.add_vertex(arrow_tip)
	surface_tool.add_vertex(arrow_head_b)
	
	surface_tool.set_color(COLOR_HEIGHT)
	surface_tool.add_vertex(Vector3.DOWN * height)
	surface_tool.add_vertex(Vector3.ZERO)
	
	surface_tool.commit(array_mesh)
	
	return array_mesh


func _get_indicator_material() -> StandardMaterial3D:
	var indicator_material: StandardMaterial3D = StandardMaterial3D.new()
	
	indicator_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	indicator_material.vertex_color_use_as_albedo = true
	indicator_material.no_depth_test = true
	
	return indicator_material


func _to_string() -> String:
	return "%s(height: %.2f, scale: %.2f)" % [NAME, height, geometry_scale]
#endregion
