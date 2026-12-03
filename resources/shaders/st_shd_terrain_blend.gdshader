shader_type spatial;

uniform sampler2D st_blend_textures[8] : source_color, filter_linear_mipmap, repeat_enable;
uniform float st_blend_thresholds[8];
uniform vec2 st_blend_tile_scales[8];
uniform int st_blend_layer_count = 0;
uniform float st_blend_smoothness = 0.15;

varying float v_elevation;

void vertex() {
	v_elevation = UV2.x;
}

void fragment() {
	float weights[8];
	float weight_sum = 0.0;

	for (int i = 0; i < st_blend_layer_count; i++) {
		float distance_to_threshold = abs(v_elevation - st_blend_thresholds[i]);

		weights[i] = 1.0 - smoothstep(0.0, max(st_blend_smoothness, 0.0001), distance_to_threshold);
		weight_sum += weights[i];
	}

	if (weight_sum < 0.0001) {
		weights[0] = 1.0;
		weight_sum = 1.0;
	}

	vec3 blended = vec3(0.0);

	for (int i = 0; i < st_blend_layer_count; i++) {
		blended += texture(st_blend_textures[i], UV * st_blend_tile_scales[i]).rgb
			* (weights[i] / weight_sum);
	}

	ALBEDO = blended * COLOR.rgb;
}
