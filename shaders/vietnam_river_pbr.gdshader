shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Nước sông phù sa đồng bằng Bắc Bộ (không dùng xanh cyan rực rỡ)
uniform vec3 shallow_silt : source_color = vec3(0.24, 0.26, 0.20);
uniform vec3 deep_river : source_color = vec3(0.10, 0.14, 0.12);
uniform vec3 sky_reflect : source_color = vec3(0.45, 0.50, 0.52);
uniform float flow_speed = 0.22;

varying vec3 world_pos;

float ripple(vec2 p, float t) {
	float w1 = sin(p.x * 0.35 + p.y * 0.15 + t * 1.1) * cos(p.y * 0.28 - t * 0.8);
	float w2 = sin((p.x * 0.7 - p.y * 0.6) + t * 1.6) * 0.45;
	return (w1 + w2) * 0.045;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += ripple(world_pos.xz, TIME * flow_speed);
}

void fragment() {
	float t = TIME * flow_speed;
	float eps = 0.25;
	float hL = ripple(world_pos.xz - vec2(eps, 0.0), t);
	float hR = ripple(world_pos.xz + vec2(eps, 0.0), t);
	float hD = ripple(world_pos.xz - vec2(0.0, eps), t);
	float hU = ripple(world_pos.xz + vec2(0.0, eps), t);

	vec3 n = normalize(vec3(hL - hR, 2.0 * eps, hD - hU));
	NORMAL = normalize(mix(NORMAL, n, 0.55));

	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.5);
	vec3 col = mix(deep_river, shallow_silt, 0.35 + 0.35 * fresnel);
	col = mix(col, sky_reflect, fresnel * 0.42);

	ALBEDO = col;
	ROUGHNESS = 0.16;
	METALLIC = 0.08;
	ALPHA = 0.90;
}
