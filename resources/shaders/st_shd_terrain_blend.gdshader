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

// Samples st_blend_textures via constant indices only, since GLSL 1.30+ forbids
// indexing a sampler array with a non-constant expression (fails to compile on
// Mesa/AMD-Intel Linux drivers even though NVIDIA/Windows tolerates it).
vec3 sample_blend_texture(int index, vec2 uv) {
	if (index == 0) {
		return texture(st_blend_textures[0], uv).rgb;
	} else if (index == 1) {
		return texture(st_blend_textures[1], uv).rgb;
	} else if (index == 2) {
		return texture(st_blend_textures[2], uv).rgb;
	} else if (index == 3) {
		return texture(st_blend_textures[3], uv).rgb;
	} else if (index == 4) {
		return texture(st_blend_textures[4], uv).rgb;
	} else if (index == 5) {
		return texture(st_blend_textures[5], uv).rgb;
	} else if (index == 6) {
		return texture(st_blend_textures[6], uv).rgb;
	}
	
	return texture(st_blend_textures[7], uv).rgb;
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
		blended += sample_blend_texture(i, UV * st_blend_tile_scales[i])
			* (weights[i] / weight_sum);
	}

	ALBEDO = blended * COLOR.rgb;
}
