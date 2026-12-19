shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never;

// 低模玻璃：暗色本体 + 菲涅尔天空反光 + 底部脏边，不参与场景光照。
uniform vec4 glass_tint : source_color = vec4(0.07, 0.1, 0.13, 0.58);
uniform vec4 sky_tint : source_color = vec4(0.55, 0.62, 0.72, 1.0);
uniform float fresnel_power = 3.0;
uniform float dirt_height = 0.22;
uniform vec4 dirt_tint : source_color = vec4(0.23, 0.18, 0.13, 1.0);

void fragment() {
	vec3 view_dir = normalize(-VERTEX);
	float facing = clamp(dot(normalize(NORMAL), view_dir), 0.0, 1.0);
	float fresnel = pow(1.0 - facing, fresnel_power);

	vec3 color = mix(glass_tint.rgb, sky_tint.rgb, 0.12 + fresnel * 0.78);
	float alpha = clamp(glass_tint.a + fresnel * 0.22, 0.0, 1.0);

	// 底部脏边：越靠下越脏、越不透明
	float dirt = 1.0 - smoothstep(0.0, dirt_height, UV.y);
	color = mix(color, dirt_tint.rgb, dirt * 0.75);
	alpha = clamp(alpha + dirt * 0.2, 0.0, 1.0);

	ALBEDO = color;
	ALPHA = alpha;
}
