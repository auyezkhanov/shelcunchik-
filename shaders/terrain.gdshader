// The arena: live snow cover from the SnowField data texture (R depth, G water, B ice).
// Shape comes from the vertex shader; all the detail (ripples, crevice shading, trampled
// snow, frozen ground, ice) is per pixel so drifts read as soft, heavy snow.
shader_type spatial;
render_mode cull_back;

#include "res://shaders/snow_common.gdshaderinc"

uniform sampler2D data : filter_linear, repeat_disable;
uniform vec3 ground : source_color = vec3(0.4, 0.3, 0.25);
uniform vec2 cells = vec2(80.0, 45.0);
uniform vec2 size_m = vec2(32.0, 18.0);
uniform float snow_h = 0.55;
uniform float bank_h = 0.55;
// the sled run: the snow slides toward the camera by this many cells (the banks stay put)
uniform float scroll = 0.0;

varying vec2 v_uv;

// Smooth (B-spline) sampling of the low-res data texture, from four bilinear taps:
// plain bilinear filtering shows the 80x45 cell grid as stair-steps along snow edges.
vec4 sample_smooth(vec2 uv) {
	vec2 st = uv * cells - 0.5;
	vec2 i = floor(st);
	vec2 f = st - i;
	vec2 f2 = f * f;
	vec2 f3 = f2 * f;
	vec2 w0 = (1.0 - 3.0 * f + 3.0 * f2 - f3) / 6.0;
	vec2 w1 = (4.0 - 6.0 * f2 + 3.0 * f3) / 6.0;
	vec2 w2 = (1.0 + 3.0 * f + 3.0 * f2 - 3.0 * f3) / 6.0;
	vec2 w3 = f3 / 6.0;
	vec2 g0 = w0 + w1;
	vec2 g1 = w2 + w3;
	vec2 h0 = (i - 1.0 + w1 / g0 + 0.5) / cells;
	vec2 h1 = (i + 1.0 + w3 / g1 + 0.5) / cells;
	return g0.y * (g0.x * textureLod(data, vec2(h0.x, h0.y), 0.0) + g1.x * textureLod(data, vec2(h1.x, h0.y), 0.0))
			+ g1.y * (g0.x * textureLod(data, vec2(h0.x, h1.y), 0.0) + g1.x * textureLod(data, vec2(h1.x, h1.y), 0.0));
}

// Cheap one-octave ripples for the per-pixel normal (sampled four times per pixel).
float ripples_fast(vec2 p) {
	float w = p.x * 0.8 + p.y * 2.6 + noise(p * 0.7) * 3.0;
	return (sin(w * 2.2) * 0.5 + 0.5) * 0.7 + noise(p * 3.0) * 0.3;
}

float edge_cells(vec2 uv) {
	vec2 p = uv * cells;
	return min(min(p.x, cells.x - p.x), min(p.y, cells.y - p.y));
}

// A low snow bank along the border; exactly bank_h at the edge so the valley meets it.
float bank(vec2 uv) {
	return smoothstep(2.6, 0.0, edge_cells(uv));
}

vec2 scrolled(vec2 uv) {
	return uv - vec2(0.0, scroll / cells.y);
}

float height_at(vec2 uv) {
	vec2 suv = scrolled(uv);
	float depth = textureLod(data, suv, 0.0).r;
	float drift = smoothstep(0.04, 1.0, depth) * snow_h * (0.8 + 0.4 * noise(suv * cells * 0.9));
	float b = bank(uv);
	return max(drift, b * bank_h * (1.0 + 0.25 * noise(uv * cells * 0.6) * (1.0 - b)));
}

// Fine surface relief (wind ripples, grain), only for the per-pixel normal.
float relief(vec2 p, float snow) {
	return snow * (ripples_fast(p * 1.6) * 0.035 + noise(p * 7.0) * 0.012) + (1.0 - snow) * noise(p * 5.0) * 0.02;
}

varying vec3 v_normal;  // world-space normal of the big shapes (drifts, bank)
varying float v_ao;     // crevice shading

void vertex() {
	vec2 uv = UV;
	float h = height_at(uv);
	VERTEX.y += h;
	v_uv = uv;
	// the big shapes are smooth at vertex spacing, so their normal and crevice shading
	// are computed here, per vertex, instead of per pixel
	vec2 e = 0.6 / cells;
	float hx = height_at(uv + vec2(e.x, 0.0)) - height_at(uv - vec2(e.x, 0.0));
	float hz = height_at(uv + vec2(0.0, e.y)) - height_at(uv - vec2(0.0, e.y));
	v_normal = normalize(vec3(-hx / (2.0 * e.x * size_m.x), 1.0, -hz / (2.0 * e.y * size_m.y)));
	vec2 r = 1.8 / cells;
	float around = (height_at(uv + vec2(r.x, 0.0)) + height_at(uv - vec2(r.x, 0.0))
			+ height_at(uv + vec2(0.0, r.y)) + height_at(uv - vec2(0.0, r.y))) * 0.25;
	v_ao = clamp(1.0 - (around - h) * 2.6, 0.45, 1.0);
}

void fragment() {
	vec2 uv = scrolled(v_uv);
	vec2 p = uv * size_m;
	// a little noise in the lookup breaks up the remaining regularity of the cell grid
	vec2 warp = (vec2(noise(p * 0.9), noise(p * 0.9 + 17.3)) - 0.5) * 1.2 / cells;
	vec3 d = sample_smooth(uv + warp).rgb;
	float ao = v_ao;

	float f = noise(p * 1.3) * 0.65 + noise(p * 2.7) * 0.35;
	float fresh = max(smoothstep(0.16, 0.36, d.r + (f - 0.5) * 0.22), bank(v_uv));
	float packed = smoothstep(0.0, 0.1, d.r + (f - 0.5) * 0.08);

	// big-shape normal tilted by the fine relief (three cheap samples)
	float e = 0.03;
	float r0 = relief(p, fresh);
	vec3 n = normalize(v_normal + vec3(-(relief(p + vec2(e, 0.0), fresh) - r0) / e, 0.0,
			-(relief(p + vec2(0.0, e), fresh) - r0) / e));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);

	// bare ground: the level's own colour (pink meadow, green forest floor...), frosted
	float luma = dot(ground, vec3(0.299, 0.587, 0.114));
	vec3 earth = mix(vec3(luma), ground, 0.9) * (0.52 + 0.2 * noise(p * 2.2));
	earth = mix(earth, vec3(0.86, 0.9, 0.97), step(0.9, noise(p * 26.0)) * 0.4);
	// trampled snow: a thin grey-blue crust
	vec3 trampled = vec3(0.7, 0.76, 0.9) * (0.88 + 0.2 * noise(p * 4.0));
	vec3 snow = vec3(0.93, 0.95, 1.0) * (0.95 + 0.05 * f);

	vec3 col = mix(earth, trampled, packed * 0.3);
	col = mix(col, snow, fresh);
	col *= mix(vec3(0.62, 0.7, 0.9), vec3(1.0), ao);
	float rough = mix(0.95, 0.82, fresh);
	vec3 glow = vec3(0.0);

	// open water: deep blue with light drifting across it and a pale foam line at the edge
	float water = smoothstep(0.15, 0.45, d.g);
	if (water > 0.001) {
		float flow = noise(vec2(p.x * 0.9 + TIME * 0.5, p.y * 2.6)) * 0.6
				+ noise(vec2(p.x * 2.3 - TIME * 0.8, p.y * 5.0 + TIME * 0.2)) * 0.4;
		vec3 wc = mix(vec3(0.03, 0.17, 0.48), vec3(0.14, 0.47, 0.82), flow);
		wc += vec3(0.5, 0.7, 0.8) * smoothstep(0.7, 0.9, flow) * 0.45;
		float foam = water * (1.0 - smoothstep(0.5, 0.9, d.g));
		wc = mix(wc, vec3(0.86, 0.95, 1.0), foam * 0.75);
		col = mix(col, wc, water);
		rough = mix(rough, 0.12, water);
		glow = wc * water * 0.32;
	}
	// ice: clear pale blue, a few long cracks and faint skate scratches
	float ice = smoothstep(0.15, 0.45, d.b);
	if (ice > 0.001) {
		vec3 icec = mix(vec3(0.5, 0.76, 0.97), vec3(0.85, 0.95, 1.0), noise(p * 0.45) * 0.6 + f * 0.4);
		float crack = smoothstep(0.02, 0.0, abs(noise(p * 0.55 + 3.1) - 0.5)) * smoothstep(0.35, 0.6, noise(p * 0.3 + 9.0));
		float scratch = smoothstep(0.985, 1.0, sin(p.x * 9.0 + p.y * 23.0 + noise(p * 1.5) * 9.0)) * 0.3;
		icec = mix(icec, vec3(0.97, 0.99, 1.0), max(crack * 0.8, scratch));
		col = mix(col, icec, ice * 0.97);
		rough = mix(rough, 0.1, ice);
		glow = mix(glow, icec * 0.1, ice);
	}

	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = 0.5;
	// glitter: tiny ice crystals catching the light; they shift as the camera moves
	EMISSION = vec3(0.9, 0.95, 1.0) * glints(p, VIEW, 14.0) * fresh * ao * 1.6 + glow;
}

void light() {
	float snowy = smoothstep(0.55, 0.85, dot(ALBEDO, vec3(0.333)));
	DIFFUSE_LIGHT += snow_diffuse(NORMAL, LIGHT, LIGHT_COLOR, ATTENUATION, snowy);
	SPECULAR_LIGHT += snow_specular(NORMAL, LIGHT, VIEW, LIGHT_COLOR, ATTENUATION, ROUGHNESS);
}
