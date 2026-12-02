@icon("resources/icons/st.svg")
class_name ShaperTech

#region Enums
enum PresetType {NONE, CIRCLE, RECTANGLE, TORUS, BLOB}
enum MaterialType {SOLID, TRANSPARENT, DISABLED}
enum MaterialReverseFacesMode {DISABLED, ENABLED, AUTOMATIC}
#endregion

#region Constants
const DEFAULT_MATERIAL_SOLID: StandardMaterial3D = preload("uid://vde58ckktsu5")
const DEFAULT_MATERIAL_TRANSPARENT: StandardMaterial3D = preload("uid://c6ukoruhpitps")
const DEFAULT_GEOMETRY_SCALE: float = 32.0
const DEFAULT_COLLISION_LAYER: int = 1
const DEFAULT_COLLISION_MASK: int = 1
const MIN_GEOMETRY_SCALE: float = 0.001
const MAX_GEOMETRY_SCALE: float = 128.0

const MIN_DIRECTION_LENGTH: float = 0.0001
const MIN_DISTANCE_LENGTH: float = 0.001

const MIN_POLYGON_POINTS: int = 3
const MIN_WALL_POINTS: int = 2
const SLOPE_POINT_COUNT: int = 2
const CABLE_POINT_COUNT: int = 2
const TRIANGLE_INDEX_COUNT: int = 3
const MAX_PRESET_DETAIL: int = 128
const MIN_CURVE_SEGMENTS: int = 1
const MIN_CORNER_RATIO: float = 0.0
const MAX_CORNER_RATIO: float = 1.0
const MIN_GRID_RESOLUTION: int = 1
const MAX_GRID_RESOLUTION: int = 256
const MAX_TERRAIN_BLEND_LAYERS: int = 8
const MIN_CABLE_SIDES: int = 3
const MAX_CABLE_SIDES: int = 32

const ERROR_GEOMETRY_SCALE_MUST_BE_POSITIVE: String = (
	"%s geometry_scale must be greater than zero."
	)
const ERROR_CABLE_RADIUS_MUST_BE_POSITIVE: String = (
	"%s geometry_tube_radius must be greater than zero."
	)
const ERROR_TERRAIN_TEXTURE_REQUIRED: String = "%s requires a texture to build terrain."
const ERROR_TERRAIN_IMAGE_UNAVAILABLE: String = (
	"%s could not read image data from its texture."
	)
const ERROR_TERRAIN_BLEND_LAYERS_EXCEEDED: String = (
	"%s supports at most %d blend layers; extra layers will be ignored."
	)

const ICON_TOOL_BUILD: String = "MeshInstance3D"
const ICON_TOOL_OFFSET_EXPAND: String = "ZoomMore"
const ICON_TOOL_OFFSET_SHRINK: String = "ZoomLess"
const ICON_TOOL_FLIP_HORIZONTAL: String = "MirrorX"
const ICON_TOOL_FLIP_VERTICAL: String = "MirrorY"
const ICON_TOOL_PRESET_APPLY: String = "Reload"
const ICON_TOOL_JITTER: String = "RandomNumberGenerator"
const ICON_TOOL_SUBDIVIDE: String = "Curve2D"

const DEFAULT_MARKER_ARROW_LENGTH: float = 24.0
const DEFAULT_MARKER_HEIGHT_SCALE: float = 16.0
const MARKER_ORIGIN_DOT_RADIUS: float = 3.0
const MARKER_LINE_WIDTH: float = 1.5
const MARKER_ARROW_HEAD_ANGLE: float = 0.5
const MARKER_ARROW_HEAD_LENGTH_RATIO: float = 0.25
const MARKER_LABEL_OFFSET: Vector2 = Vector2(4.0, 0.0)
const MARKER_HEIGHT_LABEL_FORMAT: String = "%.2f"
const MARKER_COLOR_ORIGIN: Color = Color("8eefda")
const MARKER_COLOR_DIRECTION: Color = Color("8da5f3")
const MARKER_COLOR_HEIGHT: Color = Color("d4dcfc")

const TRIGGER_INDICATOR_COLOR: Color = Color("8eefda", 0.25)
#endregion
