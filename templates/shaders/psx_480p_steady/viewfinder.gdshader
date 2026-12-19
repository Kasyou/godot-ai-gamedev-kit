// 取景器叠加层：CCD 噪点 + 暗角
shader_type canvas_item;

uniform float grain = 0.04;
uniform float vignette = 0.42;

float rand(vec2 co) {
	return fract(sin(dot(co, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float t = floor(TIME * 24.0);
	float n = rand(floor(FRAGCOORD.xy / 3.0) + vec2(t, t * 0.37));
	float d = distance(UV, vec2(0.5));
	float v = smoothstep(0.3, 0.8, d) * vignette;
	float g = grain * n;
	float a = clamp(v + g, 0.0, 1.0);
	vec3 col = mix(vec3(n), vec3(0.0), v / max(v + g, 0.0001));
	COLOR = vec4(col, a);
}
