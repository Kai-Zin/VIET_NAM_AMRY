shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 shallow_color : source_color = vec3(0.22, 0.36, 0.28);
uniform vec3 deep_color : source_color = vec3(0.08, 0.20, 0.18);
uniform vec3 foam_color : source_color = vec3(0.75, 0.82, 0.78);
uniform float wave_speed = 0.35;

varying vec3 world_pos;

float wave(vec2 p, float t) {
	float w1 = sin(p.x * 0.45 + t * 1.4) * cos(p.y * 0.35 + t * 1.1);
	float w2 = sin((p.x + p.y) * 0.8 - t * 1.9) * 0.5;
	return (w1 + w2) * 0.08;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = wave(world_pos.xz, TIME * wave_speed);
	VERTEX.y += h;
}

void fragment() {
	float t = TIME * wave_speed;
	float eps = 0.2;
	float hL = wave(world_pos.xz - vec2(eps, 0.0), t);
	float hR = wave(world_pos.xz + vec2(eps, 0.0), t);
	float hD = wave(world_pos.xz - vec2(0.0, eps), t);
	float hU = wave(world_pos.xz + vec2(0.0, eps), t);

	vec3 n = normalize(vec3(hL - hR, 2.0 * eps, hD - hU));
	NORMAL = normalize(mix(NORMAL, n, 0.65));

	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 water_col = mix(deep_color, shallow_color, clamp(fresnel * 1.4 + 0.2, 0.0, 1.0));
	water_col = mix(water_col, foam_color, smoothstep(0.78, 0.96, fresnel) * 0.35);

	ALBEDO = water_col;
	ROUGHNESS = 0.12;
	METALLIC = 0.15;
	ALPHA = 0.86;
}
