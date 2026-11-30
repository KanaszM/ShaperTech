@icon("../resources/icons/st_terrain_container.svg")
@tool
class_name STTerrainContainer extends STContainer

#region Constants
const NAME_LOCAL: String = "STTerrainContainer"
#endregion

#region Exports
@export_group("Layers", "layers_")
@export var layers_auto_height_enabled: bool = true
@export_range(0.0, 1000.0, 0.001, "or_greater") var layers_auto_height_step: float = 1.0
@export var layers_auto_color_enabled: bool = true
@export_range(0.0, 1.0, 0.01) var layers_auto_color_saturation: float = 0.6
@export_range(0.0, 1.0, 0.01) var layers_auto_color_value: float = 0.9
@export_range(0.0, 1.0, 0.01) var layers_auto_color_alpha: float = 0.35

@export_group("Slope", "slope_")
@export_range(-1.0, 1.0, 0.01, "or_less", "or_greater") var slope_percentage: float
@export_range(-16, 16, 1, "or_less", "or_greater") var slope_segments: int

@export_subgroup("Curve", "slope_curve_")
@export_range(-1.0, 1.0, 0.001) var slope_curve_value: float
@export_range(-8.0, 8.0, 0.01, "or_less", "or_greater") var slope_curve_strength: float
#endregion

#region Public Methods
func build() -> void:
	if layers_auto_color_enabled:
		_update_layer_auto_colors()
	
	super.build()
#endregion

#region Private Methods
func _update_layer_auto_colors() -> void:
	var index: int = 0
	
	for child: Node in get_children():
		if child is STTerrainLayer:
			(child as STTerrainLayer).color = Color.from_hsv(
				fmod(index * ShaperTech.TERRAIN_LAYER_AUTO_COLOR_HUE_STEP, 1.0),
				layers_auto_color_saturation,
				layers_auto_color_value,
				layers_auto_color_alpha,
				)
			
			index += 1


func _to_string() -> String:
	return "%s(children: %d, height_offset: %.2f)" % [NAME_LOCAL, get_child_count(), height_offset]
#endregion
