shader_type canvas_item;
// Diegetic, HUD-free vital feedback vignette overlay:
//   low health = dark blood-red edge vignette
//   fatigue    = cool dark charcoal/slate edge vignette (never red)
//   hunger     = subtle cool-grey desaturated shadow (never red)
// Each channel keeps its own palette and weight so tired/hungry players never see blood-red edges.

uniform float low_health : hint_range(0.0, 1.0) = 0.0;
uniform float fatigue : hint_range(0.0, 1.0) = 0.0;
uniform float hunger : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 d = (UV - vec2(0.5)) * vec2(1.0, 0.86);
	float r = length(d);
	float edge = smoothstep(0.30, 0.74, r);

	float a_health = clamp(edge * low_health * 0.94, 0.0, 1.0);
	float a_fatigue = clamp(edge * fatigue * 0.30, 0.0, 1.0);
	float a_hunger = clamp(edge * hunger * 0.14, 0.0, 1.0);

	vec3 col_health = mix(vec3(0.44, 0.02, 0.02), vec3(0.10, 0.0, 0.0), edge);
	vec3 col_fatigue = mix(vec3(0.10, 0.12, 0.15), vec3(0.03, 0.04, 0.06), edge);
	vec3 col_hunger = mix(vec3(0.15, 0.16, 0.17), vec3(0.05, 0.055, 0.06), edge);

	float weight_sum = a_health + a_fatigue + a_hunger;
	vec3 col = vec3(0.0);
	if (weight_sum > 0.0001) {
		col = (col_health * a_health + col_fatigue * a_fatigue + col_hunger * a_hunger) / weight_sum;
	}
	float a = clamp(weight_sum, 0.0, 0.92);
	COLOR = vec4(col, a);
}
