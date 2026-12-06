// Final colour grade over the 3D view (drawn under the HUD): a gentle S-curve, a little
// more saturation, cool shadows and warm highlights, as in a winter-night film still.
shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float contrast = 1.03;
uniform float saturation = 1.12;
uniform vec3 shadow_tint = vec3(0.88, 0.94, 1.08);
uniform vec3 highlight_tint = vec3(1.05, 1.0, 0.94);

const float KNEE = 0.66;
const float ROLLOFF = 0.8;

void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
	c = mix(vec3(l), c, saturation);
	// S-curve around mid grey keeps whites from clipping harder
	c = clamp(c, 0.0, 1.0);
	c = mix(c, c * c * (3.0 - 2.0 * c), contrast - 1.0);
	c *= mix(shadow_tint, highlight_tint, smoothstep(0.15, 0.85, l));
	// soft shoulder: wide fields of sunlit snow settle at a calm off-white instead of
	// burning out, which is what made the picture tiring to look at
	vec3 over = max(c - KNEE, 0.0);
	c = min(c, vec3(KNEE)) + over * ROLLOFF / (1.0 + over);
	COLOR = vec4(c, 1.0);
}
