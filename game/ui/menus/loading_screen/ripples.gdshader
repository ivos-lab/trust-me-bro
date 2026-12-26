shader_type canvas_item;
// The lizard's ripples, in between the 16 hand-drawn ones, at any frame rate.
// "drawings" holds each drawing as a distance to its lines (red) and how far its lines travel outward
// before the next drawing takes over (green). TEXTURE is ripple_guide.png: the outward direction (red, green)
// and a random patchwork (blue), so lines hand over at different moments and never all at once.
uniform sampler2D drawings : filter_linear, repeat_disable;
uniform sampler2D body : filter_linear, repeat_disable; // only used by the shadow
uniform vec4 tint : source_color = vec4(0.545, 0.851, 0.973, 1.0);
uniform bool is_shadow = false;
uniform int body_frame = 0;
uniform float clock = 0.0;                                  // seconds, set by the loading screen
uniform float drawings_per_second : hint_range(1.0, 12.0) = 4.0;

const vec2 SIZE = vec2(1062.0, 921.0); // area of the ripples, in art pixels
const vec4 BODY = vec4(214.0, 304.0, 534.0, 390.0); // where the lizard sits in it

vec4 drawing(int n, vec2 p) {
	n = n % 16;
	vec2 u = clamp(p / SIZE, vec2(0.004), vec2(0.996));
	return texture(drawings, (vec2(float(n % 4), float(n / 4)) + u) / 4.0);
}
float edge(vec4 t) { return (t.r - 0.5) * 40.0; }

void fragment() {
	vec2 p = UV * SIZE;
	vec3 guide = texture(TEXTURE, UV).rgb * 2.0 - 1.0;
	float c = mod(clock * drawings_per_second, 16.0);
	int n = int(c);
	float s = fract(c);
	float go = drawing(n, p).g * 50.0;
	float a = edge(drawing(n, p - guide.rg * go * s));               // this drawing, moving away from the body
	float b = edge(drawing(n + 1, p + guide.rg * go * (1.0 - s)));   // the next one, arriving from the body
	float t = clamp(s * 1.7 - 0.7 * (guide.b * 0.5 + 0.5), 0.0, 1.0);
	float lines = max(mix(a, b, s), max(a - 9.0 * pow(t, 1.5), b - 9.0 * pow(1.0 - t, 1.5)));
	float soft = max(length(dFdx(p)), 0.8);
	float cover = clamp(lines / soft + 0.5, 0.0, 1.0);
	if (is_shadow) {
		vec2 u = (p - BODY.xy) / BODY.zw;
		if (u.x > 0.0 && u.y > 0.0 && u.x < 1.0 && u.y < 1.0) {
			cover = max(cover, textureLod(body, (vec2(float(body_frame % 8), float(body_frame / 8)) + u) / 8.0, 0.0).a);
		}
	}
	COLOR = vec4(tint.rgb, tint.a * cover);
}
