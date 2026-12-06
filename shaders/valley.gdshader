// The snowy valley around the arena: rolling hills that rise away from the field and
// mountains in the haze. Stage.valley_height() is the same formula on the CPU, so props
// stand exactly on the slopes; keep the two in sync.
shader_type spatial;
render_mode cull_back;

#include "res://shaders/snow_common.gdshaderinc"

uniform vec2 arena_origin = vec2(0.0);
uniform vec2 arena_size = vec2(32.0, 18.0);
uniform float bank_h = 0.55;

varying vec3 v_world;

float valley_height(vec2 p) {
	p -= arena_origin;
	vec2 c = arena_size * 0.5;
	vec2 q = max(abs(p - c) - c, vec2(0.0));
	float d = length(q);
	// the camera looks from the +Z side: keep that side low so it never blocks the view
	float side = mix(1.0, 0.4, step(arena_size.y, p.y));
	float hills = max(0.3, 3.0 + 2.2 * sin(p.x * 0.11 + 1.3) * sin(p.y * 0.13 + 0.7)
			+ 1.2 * sin(p.x * 0.27 + p.y * 0.19));
	float far = smoothstep(18.0, 60.0, d) * (9.0 + 4.0 * sin(p.x * 0.05 + 0.4));
	return bank_h + (smoothstep(0.0, 16.0, d) * hills + far) * side;
}

varying vec3 v_normal;

float ripples_fast(vec2 p) {
	float w = p.x * 0.8 + p.y * 2.6 + noise(p * 0.7) * 3.0;
	return (sin(w * 2.2) * 0.5 + 0.5) * 0.7 + noise(p * 3.0) * 0.3;
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += valley_height(w.xz);
	v_world = w;
	// hill shape normal per vertex; fine ripples are added per pixel
	float e = 0.5;
	float hx = valley_height(w.xz + vec2(e, 0.0)) - valley_height(w.xz - vec2(e, 0.0));
	float hz = valley_height(w.xz + vec2(0.0, e)) - valley_height(w.xz - vec2(0.0, e));
	v_normal = normalize(vec3(-hx / (2.0 * e), 1.0, -hz / (2.0 * e)));
}

void fragment() {
	vec2 p = v_world.xz;
	float e = 0.05;
	float r0 = ripples_fast(p * 0.9);
	vec3 n = normalize(v_normal + vec3(-(ripples_fast(p * 0.9 + vec2(e, 0.0)) - r0) / e * 0.05, 0.0,
			-(ripples_fast(p * 0.9 + vec2(0.0, e)) - r0) / e * 0.05));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float f = noise(p * 0.6) * 0.6 + noise(p * 1.4) * 0.4;
	ALBEDO = vec3(0.84, 0.88, 0.96) * (0.9 + 0.1 * f);
	ROUGHNESS = 0.85;
	SPECULAR = 0.5;
	EMISSION = vec3(0.9, 0.95, 1.0) * glints(p, VIEW, 10.0) * 0.7;
}

void light() {
	DIFFUSE_LIGHT += snow_diffuse(NORMAL, LIGHT, LIGHT_COLOR, ATTENUATION, 1.0);
	SPECULAR_LIGHT += snow_specular(NORMAL, LIGHT, VIEW, LIGHT_COLOR, ATTENUATION, ROUGHNESS);
}
