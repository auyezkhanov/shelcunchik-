// Shared snow shading: noise helpers and a light model for snow.
// Snow scatters light inside itself, so it never goes fully black on the shadow side:
// the terminator is wrapped and tinted blue, the way real snow looks at dusk.

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		s += a * noise(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return s;
}

// Sparse ice-crystal glints: tiny round dots that flicker as the view direction changes.
float glints(vec2 p, vec3 view, float density) {
	vec2 g = p * density;
	vec2 cell = floor(g);
	float on = step(0.99, hash(cell + floor(dot(view, vec3(7.0, 3.0, 5.0)) * 4.0)));
	return on * smoothstep(0.16, 0.04, length(fract(g) - 0.5));
}

// Wind-carved ripples (sastrugi): long, slightly wavy ridges.
float ripples(vec2 p) {
	float w = p.x * 0.8 + p.y * 2.6 + fbm(p * 0.7) * 3.0;
	return (sin(w * 2.2) * 0.5 + 0.5) * 0.6 + fbm(p * 3.0) * 0.4;
}

// Diffuse light for a surface; `snowy` 0..1 switches on the snow look.
vec3 snow_diffuse(vec3 n, vec3 l, vec3 light_color, float attenuation, float snowy) {
	float ndl = dot(n, l);
	float wrap = 0.4 * snowy;
	float d = clamp((ndl + wrap) / (1.0 + wrap), 0.0, 1.0);
	// cool, slightly blue light where snow turns away from the moon
	float terminator = snowy * (1.0 - smoothstep(-0.1, 0.55, ndl));
	vec3 tint = mix(vec3(1.0), vec3(0.5, 0.68, 1.0), terminator);
	return d * attenuation * light_color * tint / PI;
}

vec3 snow_specular(vec3 n, vec3 l, vec3 v, vec3 light_color, float attenuation, float roughness) {
	vec3 h = normalize(l + v);
	float shin = mix(300.0, 6.0, roughness);
	float s = pow(max(dot(n, h), 0.0), shin) * (1.0 - roughness) * 1.6;
	return s * attenuation * light_color;
}
