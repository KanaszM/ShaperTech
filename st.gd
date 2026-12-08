@icon("../resources/icons/st_ico.svg")
class_name ShaperTech

#region Enums
enum PresetType {NONE, CIRCLE, RECTANGLE, TORUS, BLOB}
enum MaterialType {SOLID, TRANSPARENT, DISABLED}
enum MaterialReverseFacesMode {DISABLED, ENABLED, AUTOMATIC}
#endregion

#region Constants (Defaults)
const DEFAULT_GEOMETRY_SCALE: float = 32.0
const DEFAULT_COLLISION_LAYER: int = 1
const DEFAULT_COLLISION_MASK: int = 1
#endregion

#region Constants (Values)
const BOUNDS_GEOMETRY_SCALE: Vector3 = Vector3(0.001, 128.0, 0.001)

const MIN_DIRECTION_LENGTH: float = 0.0001
const MIN_DISTANCE_LENGTH: float = 0.001
const MIN_POLYGON_POINTS: int = 3

const MAX_PRESET_DETAIL: int = 128

const COUNT_TRIANGLE_INDEX: int = 3
#endregion

#region Constants (Error Messages)
const ERROR_GEOMETRY_SCALE_MUST_BE_POSITIVE: String = (
	"%s geometry_scale must be greater than zero."
	)
const ERROR_CABLE_RADIUS_MUST_BE_POSITIVE: String = (
	"%s geometry_tube_radius must be greater than zero."
	)
const ERROR_TERRAIN_TEXTURE_REQUIRED: String = (
	"%s requires a texture to build terrain."
	)
const ERROR_TERRAIN_IMAGE_UNAVAILABLE: String = (
	"%s could not read image data from its texture."
	)
const ERROR_TERRAIN_BLEND_LAYERS_EXCEEDED: String = (
	"%s supports at most %d blend layers; extra layers will be ignored."
	)
#endregion

#region Constants (Tool Icon Names)
const ICON_TOOL_BUILD: String = "MeshInstance3D"
const ICON_TOOL_OFFSET_EXPAND: String = "ZoomMore"
const ICON_TOOL_OFFSET_SHRINK: String = "ZoomLess"
const ICON_TOOL_FLIP_HORIZONTAL: String = "MirrorX"
const ICON_TOOL_FLIP_VERTICAL: String = "MirrorY"
const ICON_TOOL_PRESET_APPLY: String = "Reload"
const ICON_TOOL_JITTER: String = "RandomNumberGenerator"
const ICON_TOOL_SUBDIVIDE: String = "Curve2D"
#endregion

#region Constants (Resources)
const MATERIAL_DEFAULT_SOLID: StandardMaterial3D = preload(
	"resources/materials/st_mat_default_solid.tres"
	)
const MATERIAL_DEFAULT_TRANSPARENT: StandardMaterial3D = preload(
	"resources/materials/st_mat_default_transparent.tres"
	)

const SHADER_CABLE_WIND: Shader = preload("resources/shaders/st_shd_cable_wind.gdshader")
const SHADER_TERRAIN_BLEND: Shader = preload("resources/shaders/st_shd_terrain_blend.gdshader")

const TEXTURE_DEFAULT: CompressedTexture2D = preload("resources/textures/st_txt_default.png")
#endregion

#region Constants (Shader Parameters)
const SHADER_PARAM_CABLE_ALBEDO_TEXTURE: StringName = &"st_cable_albedo_texture"
const SHADER_PARAM_CABLE_ALBEDO_COLOR: StringName = &"st_cable_albedo_color"
const SHADER_PARAM_CABLE_WIND_DIRECTION: StringName = &"st_cable_wind_direction"
const SHADER_PARAM_CABLE_WIND_STRENGTH: StringName = &"st_cable_wind_strength"
const SHADER_PARAM_CABLE_WIND_SPEED: StringName = &"st_cable_wind_speed"
const SHADER_PARAM_CABLE_WIND_TURBULENCE: StringName = &"st_cable_wind_turbulence"

const SHADER_PARAM_TERRAIN_BLEND_TEXTURES: StringName = &"st_blend_textures"
const SHADER_PARAM_TERRAIN_BLEND_THRESHOLDS: StringName = &"st_blend_thresholds"
const SHADER_PARAM_TERRAIN_BLEND_TILE_SCALES: StringName = &"st_blend_tile_scales"
const SHADER_PARAM_TERRAIN_BLEND_LAYER_COUNT: StringName = &"st_blend_layer_count"
const SHADER_PARAM_TERRAIN_BLEND_SMOOTHNESS: StringName = &"st_blend_smoothness"
#endregion
