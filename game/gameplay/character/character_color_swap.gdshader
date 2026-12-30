shader_type canvas_item;

// Recolors the olive lizard body and darker shaded back limbs while preserving
// bright eye sclera, dark pupils, cool-teal linework, and the red falling mouth.

uniform vec4 target_color : source_color = vec4(0.761, 0.780, 0.627, 1.0);

const float BASE_BODY_LUMINANCE = 0.775;
const float SHADOW_GAMMA = 1.25;
const float HIGHLIGHT_STRENGTH = 0.65;

varying vec4 vertex_color;

vec3 rgb_to_hsv(vec3 c) {
	vec4 k = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, k.wz), vec4(c.gb, k.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-4;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

void vertex() {
	vertex_color = COLOR;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec3 hsv = rgb_to_hsv(tex.rgb);

	// Olive body fill (hue ~55..108 deg).
	float body_h = smoothstep(0.145, 0.165, hsv.x) * (1.0 - smoothstep(0.285, 0.325, hsv.x));
	float body_s = smoothstep(0.05, 0.12, hsv.y);
	float body_mask = body_h * body_s;

	// Darker warm-olive back limbs (hue ~32..59 deg, value below bright eye sclera).
	float limb_h = smoothstep(0.085, 0.105, hsv.x) * (1.0 - smoothstep(0.15, 0.17, hsv.x));
	float limb_v = 1.0 - smoothstep(0.73, 0.77, hsv.z);
	float limb_s = smoothstep(0.12, 0.20, hsv.y);
	float limb_mask = limb_h * limb_v * limb_s;

	float mask = clamp(body_mask + limb_mask, 0.0, 1.0);

	float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	float rel = lum / BASE_BODY_LUMINANCE;
	vec3 shaded = target_color.rgb * pow(max(rel, 1.0e-4), SHADOW_GAMMA);
	vec3 lifted = mix(
		target_color.rgb,
		vec3(1.0),
		clamp((rel - 1.0) * HIGHLIGHT_STRENGTH, 0.0, 1.0)
	);
	vec3 recolored = mix(shaded, lifted, step(1.0, rel));

	vec3 final_rgb = mix(tex.rgb, recolored, mask);
	COLOR = vec4(final_rgb, tex.a) * vertex_color;
}
