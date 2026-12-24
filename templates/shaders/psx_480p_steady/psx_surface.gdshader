// PSX 表面着色器：顶点抖动 + 仿射贴图 + 逐像素光照 + 世界坐标 UV（灰盒阶段贴图自动平铺）
// 注：不使用 vertex_lighting，避免未细分的大路面/广场/地板平板丢失手电或路灯光池。
shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;

uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_enable, hint_default_white;
uniform vec4 albedo_color : source_color = vec4(1.0);

// true：按世界坐标投影 UV（适合墙/地板/CSG 灰盒）；false：使用模型自带 UV
uniform bool use_world_uv = true;
uniform float uv_scale = 1.0;          // 每米重复次数（世界 UV）
uniform vec2 uv_tiling = vec2(1.0);    // 模型 UV 平铺

// 仿射贴图强度：1 = 完全 PS1 式扭曲。大面积平面请保证网格有细分。
uniform float affine_strength : hint_range(0.0, 1.0) = 0.0;
// 顶点抖动的"虚拟分辨率"；<= 0 时关闭顶点抖动（稳态复古，久看不晃眼）
uniform float snap_resolution = 0.0;

// 程序化图案（灰盒用）
uniform float grid_density = 0.0;      // >0 时绘制格子线（如吊顶板）
uniform vec4 grid_color : source_color = vec4(0.3, 0.3, 0.3, 1.0);
uniform float grid_width = 0.04;
uniform float stripe_density = 0.0;    // >0 时绘制竖条纹（如墙纸）
uniform float stripe_strength = 0.12;
uniform float diamond_density = 0.0;   // >0 时绘制菱形暗纹

uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy = 0.0;

varying vec3 affine_uv;
varying vec2 persp_uv;

void vertex() {
	vec2 uv = UV * uv_tiling;
	if (use_world_uv) {
		vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = abs(normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz));
		if (wn.y >= wn.x && wn.y >= wn.z) {
			uv = wp.xz;
		} else if (wn.x >= wn.z) {
			uv = vec2(wp.z, -wp.y);
		} else {
			uv = vec2(wp.x, -wp.y);
		}
		uv *= uv_scale;
	}

	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	if (snap_resolution > 0.0) {
		float aspect = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
		vec2 grid = vec2(snap_resolution * aspect, snap_resolution) * 0.5;
		clip.xy = round(clip.xy / clip.w * grid) / grid * clip.w;
	}
	POSITION = clip;

	affine_uv = vec3(uv * clip.w, clip.w);
	persp_uv = uv;
}

void fragment() {
	vec2 auv = affine_uv.xy / affine_uv.z;
	vec2 uv = mix(persp_uv, auv, affine_strength);
	vec3 col = texture(albedo_tex, uv).rgb * albedo_color.rgb;

	if (stripe_density > 0.0) {
		float s = step(0.5, fract(uv.x * stripe_density));
		col *= 1.0 - s * stripe_strength;
	}
	if (diamond_density > 0.0) {
		vec2 d = abs(fract(uv * diamond_density) - 0.5);
		float dia = step(0.32, d.x + d.y) * (1.0 - step(0.42, d.x + d.y));
		col *= 1.0 - dia * stripe_strength;
	}
	if (grid_density > 0.0) {
		vec2 g = fract(uv * grid_density);
		float line = max(step(g.x, grid_width), step(g.y, grid_width));
		col = mix(col, grid_color.rgb, line);
	}

	ALBEDO = col;
	EMISSION = emission_color.rgb * emission_energy;
}
