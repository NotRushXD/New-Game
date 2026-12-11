shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform vec4 shallow_color : source_color = vec4(0.18, 0.68, 0.78, 0.85);
uniform vec4 deep_color : source_color = vec4(0.08, 0.36, 0.56, 0.92);
uniform float wave_speed : hint_range(0.1, 3.0) = 1.1;
uniform float wave_scale : hint_range(0.1, 2.0) = 0.35;

void vertex() {
	float w = sin(VERTEX.x * wave_scale + TIME * wave_speed) * cos(VERTEX.z * wave_scale + TIME * wave_speed * 0.8);
	VERTEX.y += w * 0.08;
}

void fragment() {
	float band = 0.5 + 0.5 * sin((UV.x + UV.y) * 18.0 + TIME * wave_speed * 1.4);
	vec4 col = mix(deep_color, shallow_color, band * 0.65 + 0.2);
	ALBEDO = col.rgb;
	ALPHA = col.a;
	ROUGHNESS = 0.18;
	SPECULAR = 0.6;
}
