shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Hỗ trợ nạp texture PBR thực tế (Albedo + Normal + Roughness)
uniform bool use_grass_tex = false;
uniform sampler2D grass_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform bool use_soil_tex = false;
uniform sampler2D soil_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform bool use_mud_tex = false;
uniform sampler2D mud_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

uniform bool use_rock_tex = false;
uniform sampler2D rock_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform bool use_asphalt_tex = false;
uniform sampler2D asphalt_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

uniform float water_level = -1.8;

// Màu thực tế độ bão hòa thấp (phong cách Realistic Tactical RTS)
uniform vec3 fallback_grass : source_color = vec3(0.22, 0.28, 0.15);
uniform vec3 fallback_paddy : source_color = vec3(0.27, 0.34, 0.16);
uniform vec3 fallback_soil : source_color = vec3(0.31, 0.25, 0.18);
uniform vec3 fallback_mud : source_color = vec3(0.20, 0.18, 0.14);
uniform vec3 fallback_rock : source_color = vec3(0.35, 0.35, 0.33);
uniform vec3 fallback_asphalt : source_color = vec3(0.16, 0.17, 0.18);

varying vec3 world_pos;
varying vec3 world_normal;
varying vec4 v_splat; // R: Đường nhựa, G: Đường đất, B: Ruộng lúa, A: Bờ ruộng

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise2d(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

// Chống lặp texture (Anti-tiling) bằng cách pha trộn 2 tỷ lệ UV khi zoom gần và zoom xa
vec3 sample_anti_tile(sampler2D tex, vec2 uv_world, float scale_near, float scale_far, float cam_dist) {
	vec3 c_near = texture(tex, uv_world * scale_near).rgb;
	vec3 c_far = texture(tex, uv_world * scale_far + vec2(0.37, 0.19)).rgb;
	float blend_t = smoothstep(35.0, 160.0, cam_dist);
	return mix(c_near, c_far, blend_t * 0.65);
}

// Triplanar cho vách đá dốc để không bao giờ bị kéo giãn texture
vec3 sample_rock_triplanar(vec3 wp, vec3 wn) {
	vec3 w = abs(wn);
	w = pow(w, vec3(4.0));
	w /= max(w.x + w.y + w.z, 0.0001);
	vec3 cx = texture(rock_albedo, wp.zy * 0.08).rgb;
	vec3 cy = texture(rock_albedo, wp.xz * 0.08).rgb;
	vec3 cz = texture(rock_albedo, wp.xy * 0.08).rgb;
	return cx * w.x + cy * w.y + cz * w.z;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_splat = COLOR;
}

void fragment() {
	float h = world_pos.y;
	float slope = 1.0 - clamp(world_normal.y, 0.0, 1.0);
	float cam_dist = length(CAMERA_POSITION_WORLD - world_pos);

	float n_macro = fbm(world_pos.xz * 0.018);
	float n_mid = fbm(world_pos.xz * 0.09);
	float n_micro = fbm(world_pos.xz * 0.45);

	// 1. Lấy màu từng lớp vật liệu (ưu tiên texture PBR thật, fallback nếu chưa tải)
	vec3 col_grass = use_grass_tex
		? sample_anti_tile(grass_albedo, world_pos.xz, 0.14, 0.035, cam_dist) * vec3(0.86, 0.90, 0.84)
		: fallback_grass * (0.85 + 0.30 * n_micro);

	vec3 col_soil = use_soil_tex
		? sample_anti_tile(soil_albedo, world_pos.xz, 0.16, 0.04, cam_dist)
		: fallback_soil * (0.84 + 0.32 * n_micro);

	vec3 col_mud = use_mud_tex
		? sample_anti_tile(mud_albedo, world_pos.xz, 0.16, 0.04, cam_dist)
		: fallback_mud * (0.85 + 0.28 * n_micro);

	vec3 col_rock = use_rock_tex
		? sample_rock_triplanar(world_pos, world_normal)
		: fallback_rock * (0.80 + 0.38 * n_mid);

	vec3 col_asphalt = use_asphalt_tex
		? sample_anti_tile(asphalt_albedo, world_pos.xz, 0.22, 0.06, cam_dist)
		: fallback_asphalt * (0.90 + 0.18 * n_micro);

	// 2. Pha trộn mềm mại theo địa hình tự nhiên
	vec3 final_col = col_grass;
	float final_rough = 0.88;

	// Ruộng lúa (v_splat.b) và bờ ruộng (v_splat.a)
	vec3 paddy_col = mix(col_grass * vec3(1.08, 1.12, 0.86), fallback_paddy, 0.35);
	final_col = mix(final_col, paddy_col, v_splat.b);
	final_col = mix(final_col, col_soil * 0.92, v_splat.a);

	// Vùng đồi núi & sườn dốc đá
	float rock_mask = smoothstep(0.20, 0.45, slope + (n_mid - 0.5) * 0.14);
	final_col = mix(final_col, col_rock, rock_mask);
	final_rough = mix(final_rough, 0.92, rock_mask);

	// Bờ sông & bùn phù sa
	float mud_mask = 1.0 - smoothstep(water_level - 0.4, water_level + 1.8, h + (n_mid - 0.5) * 0.6);
	final_col = mix(final_col, col_mud, mud_mask);
	final_rough = mix(final_rough, 0.42, mud_mask);

	// Đường đất làng (v_splat.g)
	float dirt_mask = smoothstep(0.15, 0.65, v_splat.g + (n_micro - 0.5) * 0.15);
	final_col = mix(final_col, col_soil, dirt_mask);
	final_rough = mix(final_rough, 0.90, dirt_mask);

	// Đường nhựa (v_splat.r)
	float road_mask = smoothstep(0.35, 0.72, v_splat.r);
	final_col = mix(final_col, col_asphalt, road_mask);
	final_rough = mix(final_rough, 0.78, road_mask);

	// Biến thiên đại cảnh giúp bản đồ 1km² có chiều sâu, không bị phẳng
	final_col *= (0.86 + 0.26 * n_macro);

	ALBEDO = final_col;
	ROUGHNESS = final_rough;
	METALLIC = 0.0;
}
