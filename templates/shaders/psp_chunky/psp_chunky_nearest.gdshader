shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;

// 世界坐标投影 UV，密度固定；光照按顶点计算（PSP 风格）
uniform sampler2D albedo_texture : source_color, filter_nearest_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec2 uv_scale = vec2(1.0, 1.0);
uniform vec2 uv_offset = vec2(0.0, 0.0);
uniform float uv_rotate : hint_range(0.0, 1.0) = 0.0;
// 0 = 世界坐标投影（可平铺材质）；1 = 模型自带 UV（门板、海报等独一张）
uniform float uv_mode : hint_range(0.0, 1.0) = 0.0;
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
// 纹理随机化：第二层采样与低频噪声混合，打散平铺重复感（0 = 关闭）
uniform float uv_variation : hint_range(0.0, 1.0) = 0.0;
// 1 = 平直着色，低模面片可见；0 = 平滑法线
uniform float flat_shading : hint_range(0.0, 1.0) = 0.0;

// 世界空间"烘焙 AO"
uniform float ao_floor_y = 0.33;
uniform float ao_band = 0.55;
uniform float ao_band_strength = 0.42;
uniform float ao_top_y = 2.62;
uniform float ao_top_strength = 0.16;
uniform float ao_soffit = 0.72;

vec2 planar_uv(vec3 p, vec3 n) {
	vec3 an = abs(n);
	if (an.y >= an.x && an.y >= an.z) {
		return p.xz;
	}
	if (an.x >= an.z) {
		return p.zy;
	}
	return p.xy;
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec3 n = NORMAL;
	if (flat_shading > 0.5) {
		n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
		if (dot(n, -normalize(VERTEX)) < 0.0) {
			n = -n;
		}
	}
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);

	vec2 uv;
	if (uv_mode > 0.5) {
		uv = UV;
	} else {
		uv = planar_uv(wp, wn);
		if (uv_rotate > 0.5) {
			uv = vec2(uv.y, -uv.x);
		}
	}
	uv = uv * uv_scale + uv_offset;

	vec3 base = texture(albedo_texture, uv).rgb;
	if (uv_variation > 0.001) {
		vec3 second = texture(albedo_texture, uv + vec2(0.371, 0.613)).rgb;
		float n = vnoise(wp.xz * 0.42 + wp.y * 0.17);
		base = mix(base, second, uv_variation * n);
	}
	base *= tint.rgb;

	float ao = 1.0;
	float up = abs(wn.y);
	if (up < 0.6) {
		ao *= mix(1.0 - ao_band_strength, 1.0, smoothstep(0.0, ao_band, wp.y - ao_floor_y));
		ao *= mix(1.0, 1.0 - ao_top_strength, smoothstep(ao_top_y, ao_top_y + 0.45, wp.y));
	} else if (wn.y < -0.5) {
		ao *= ao_soffit;
	}

	ALBEDO = base * ao;
	ROUGHNESS = 1.0;
	EMISSION = emission_color.rgb;
	NORMAL = n;
}
