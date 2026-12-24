shader_type canvas_item;
// Diegetic, HUD-free vital feedback vignette overlay:
// low_health = dark red edge vignette, fatigue = faint dark corners, hunger = subtle edge shadow.

uniform float low_health : hint_range(0.0, 1.0) = 0.0;
uniform float fatigue : hint_range(0.0, 1.0) = 0.0;
uniform float hunger : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 d = (UV - vec2(0.5)) * vec2(1.0, 0.86);
	float r = length(d);
	float edge = smoothstep(0.30, 0.74, r);
	float a = clamp(edge * (low_health * 0.94 + fatigue * 0.30 + hunger * 0.14), 0.0, 0.92);
	vec3 col = mix(vec3(0.44, 0.02, 0.02), vec3(0.10, 0.0, 0.0), edge);
	COLOR = vec4(col, a);
}
