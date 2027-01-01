shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform float water_level = -1.2;

// Màu sắc đặc trưng cảnh quan Việt Nam
uniform vec3 color_riverbed : source_color = vec3(0.28, 0.25, 0.18);
uniform vec3 color_paddy : source_color = vec3(0.32, 0.48, 0.18);
uniform vec3 color_grass : source_color = vec3(0.18, 0.34, 0.13);
uniform vec3 color_hill_forest : source_color = vec3(0.11, 0.24, 0.10);
uniform vec3 color_karst_rock : source_color = vec3(0.34, 0.35, 0.33);
uniform vec3 color_dirt_path : source_color = vec3(0.42, 0.34, 0.23);

varying vec3 world_pos;
varying vec3 world_normal;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p *= 2.05;
		a *= 0.5;
	}
	return v;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float h = world_pos.y;
	float slope = 1.0 - clamp(world_normal.y, 0.0, 1.0);

	float n_macro = fbm(world_pos.xz * 0.035);
	float n_micro = fbm(world_pos.xz * 0.35);

	// Tạo ô ruộng lúa bậc thang / đồng bằng ở vùng đất thấp phẳng
	vec2 paddy_grid = abs(fract(world_pos.xz * 0.045 + n_macro * 0.15) - 0.5);
	float paddy_bund = smoothstep(0.46, 0.49, max(paddy_grid.x, paddy_grid.y));

	vec3 col = mix(color_paddy, color_grass, smoothstep(1.5, 8.0, h + n_macro * 2.5));
	// Thêm bờ ruộng màu đất ở vùng đồng bằng
	float is_flat_plain = (1.0 - smoothstep(0.05, 0.18, slope)) * smoothstep(water_level + 0.8, water_level + 2.0, h) * (1.0 - smoothstep(4.0, 7.5, h));
	col = mix(col, color_dirt_path, paddy_bund * is_flat_plain * 0.75);

	// Rừng đồi cao
	col = mix(col, color_hill_forest, smoothstep(9.0, 22.0, h + n_macro * 4.0));

	// Vách đá vôi đặc trưng miền Bắc / miền Trung ở sườn dốc
	float rock_mask = smoothstep(0.22, 0.48, slope + (n_micro - 0.5) * 0.12);
	col = mix(col, color_karst_rock * (0.8 + 0.4 * n_micro), rock_mask);

	// Bờ sông & bùn phù sa
	float bank_mask = 1.0 - smoothstep(water_level - 0.5, water_level + 1.6, h);
	col = mix(col, color_riverbed * (0.85 + 0.3 * n_micro), bank_mask);

	// Biến thiên ánh sáng vi mô để mặt đất có chiều sâu
	col *= (0.88 + 0.24 * n_micro);

	ALBEDO = col;
	ROUGHNESS = mix(0.88, 0.55, bank_mask * 0.6);
	METALLIC = 0.0;
}
