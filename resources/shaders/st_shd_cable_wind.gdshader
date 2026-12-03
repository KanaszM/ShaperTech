shader_type spatial;

uniform sampler2D st_cable_albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 st_cable_albedo_color : source_color = vec4(1.0);
uniform vec3 st_cable_wind_direction = vec3(1.0, 0.0, 0.0);
uniform float st_cable_wind_strength = 0.15;
uniform float st_cable_wind_speed = 1.0;
uniform float st_cable_wind_turbulence = 0.35;

void vertex() {
	float sway_weight = UV2.x;
	float phase = dot(VERTEX, vec3(0.37, 0.59, 0.21));
	float primary = sin(TIME * st_cable_wind_speed + phase);
	float gust = sin(TIME * st_cable_wind_speed * 2.7 + phase * 1.3) * st_cable_wind_turbulence;
	float sway = (primary + gust) * st_cable_wind_strength * sway_weight;

	VERTEX += st_cable_wind_direction * sway;
}

void fragment() {
	ALBEDO = texture(st_cable_albedo_texture, UV).rgb * st_cable_albedo_color.rgb * COLOR.rgb;
}
