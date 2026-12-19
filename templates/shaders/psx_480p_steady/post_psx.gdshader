// 全屏后处理：降分辨率（像素化）+ 15-bit 色深量化 + Bayer 4x4 抖色
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform bool enabled = true;
uniform float target_height = 480.0;   // 虚拟竖直分辨率（480p 稳态复古）
uniform float color_levels = 24.0;     // 每通道色阶
uniform float dither_strength = 0.3;

const mat4 BAYER = mat4(
	vec4(0.0, 8.0, 2.0, 10.0),
	vec4(12.0, 4.0, 14.0, 6.0),
	vec4(3.0, 11.0, 1.0, 9.0),
	vec4(15.0, 7.0, 13.0, 5.0)
);

void fragment() {
	if (!enabled) {
		COLOR = texture(screen_tex, SCREEN_UV);
	} else {
		vec2 screen_size = 1.0 / SCREEN_PIXEL_SIZE;
		vec2 res = vec2(target_height * screen_size.x / screen_size.y, target_height);
		vec2 px = floor(SCREEN_UV * res);
		vec2 uv = (px + 0.5) / res;
		vec3 c = texture(screen_tex, uv).rgb;

		int x = int(mod(px.x, 4.0));
		int y = int(mod(px.y, 4.0));
		float b = BAYER[x][y] / 16.0 - 0.5;
		c += b * dither_strength / color_levels;
		c = floor(c * (color_levels - 1.0) + 0.5) / (color_levels - 1.0);
		COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
	}
}
