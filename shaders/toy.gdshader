// Lacquered toy paint for the characters: painted wood and enamel that catch the night.
// The scene has no reflection probes (too costly on the web), so the gloss reflects a cheap
// analytic environment instead: dark sky overhead, pale horizon, bright snow below. Fresnel
// keeps it to the edges on paint; metals (gold trim) reflect it everywhere, tinted.
shader_type spatial;
render_mode cull_back;

uniform vec3 albedo : source_color = vec3(1.0);
uniform float roughness : hint_range(0.0, 1.0) = 0.35;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform float emission = 0.0;
// baked parts (Models.bake_toy): many paints merged into one mesh, so the paint comes
// per vertex instead: COLOR = albedo, UV = (roughness, metallic), UV2.x = emission
uniform bool baked = false;
uniform float lacquer = 1.0;
uniform vec3 sky_top : source_color = vec3(0.07, 0.1, 0.24);
uniform vec3 sky_horizon : source_color = vec3(0.5, 0.56, 0.8);
uniform vec3 snow_below : source_color = vec3(0.78, 0.82, 0.92);

void fragment() {
	vec3 paint = albedo;
	float rough = roughness;
	float metal = metallic;
	float emit = emission;
	if (baked) {
		paint = COLOR.rgb;
		rough = UV.x;
		metal = UV.y;
		emit = UV2.x;
	}
	ALBEDO = paint;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = 0.6;
	// lacquer catches a bright edge; fur and cloth only a faint one
	RIM = mix(0.15, 0.6, (1.0 - rough) * (1.0 - rough));
	RIM_TINT = 0.4;

	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 r = reflect(-v, n);
	// rougher paint sees a blurrier world: pull the reflection toward the horizon tone
	float blur = rough * rough;
	vec3 env = r.y > 0.0
			? mix(sky_horizon, sky_top, smoothstep(0.0, mix(0.5, 1.6, blur), r.y))
			: mix(sky_horizon, snow_below, smoothstep(0.0, mix(0.2, 1.0, blur), -r.y));
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fresnel = 0.04 + 0.96 * pow(1.0 - ndv, 5.0);
	float gloss = (1.0 - rough);
	vec3 refl = env * mix(vec3(fresnel), paint, metal) * gloss * gloss * lacquer;
	EMISSION = refl + paint * emit;
}
