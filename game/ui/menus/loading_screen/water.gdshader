shader_type canvas_item;
// Flowing water for the loading screen. TEXTURE is water_base.png (colour, with grain strength in alpha),
// "foam" is an endless tile of the painted ribbons (red = ribbon, blue = distance to its edge).
// In LOOP seconds the water slides exactly one whole tile, so it flows forever without a restart.
uniform sampler2D foam : filter_linear, repeat_enable;
uniform sampler2D grain : filter_linear, repeat_enable;
uniform float heading = 1.0;                        // 1 = lizard travels northeast, -1 = the water itself flows northeast
uniform vec3 ribbon_color : source_color = vec3(0.490, 0.769, 0.878);
uniform float sway : hint_range(0.0, 2.0) = 1.0;    // how much ribbons bend on the way
uniform float breathe : hint_range(0.0, 2.0) = 1.0; // how much ribbons thin out and come back
uniform vec2 lizard = vec2(1540.0, 660.0);          // in art pixels

const vec2 ART = vec2(3120.0, 1440.0);
const vec2 TILE = vec2(3360.0, 2520.0);
const vec2 CAST = vec2(24.0, 180.0); // where a ribbon's shadow falls
const float LOOP = 15.0;             // 6 lizard floats of 2.5 seconds

float turn(float n) { return TAU * n * TIME / LOOP; }

// Distance travelled so far: northeast is right and up.
vec2 travel() { return vec2(TILE.x, -TILE.y) * fract(TIME / LOOP) * heading; }

// Swells that bend whatever floats at p, plus rings pushed out by the lizard, one for every float.
vec2 swell(vec2 p) {
	vec2 d = vec2(18.0, 13.0) * sin(dot(p, vec2(0.0024, 0.0036)) + turn(1.0));
	d += vec2(-9.0, 17.0) * sin(dot(p, vec2(0.0049, -0.0029)) + turn(2.0) + 1.3);
	d += vec2(11.0, -9.0) * sin(dot(p, vec2(-0.0064, 0.0073)) + turn(2.0) + 4.1);
	d += vec2(6.0, 7.0) * sin(dot(p, vec2(0.0140, 0.0096)) + turn(3.0) + 2.2);
	d += vec2(3.6, -2.8) * sin(dot(p, vec2(-0.0205, 0.0172)) + turn(4.0) + 0.4);
	vec2 r = p - lizard;
	float l = length(r * vec2(1.0, 1.25)) + 1.0;
	d += r / l * 8.0 * sin(l * 0.019 - turn(6.0)) * smoothstep(1050.0, 350.0, l) * smoothstep(120.0, 380.0, l);
	return d * sway;
}

// Slow patches that travel with the water and eat into the ribbons, so they stretch, break and come back.
float thin(vec2 q) {
	vec2 k = TAU * q / TILE;
	float n = sin(dot(k, vec2(2.0, 1.0)) + turn(1.0) + 2.0) + sin(dot(k, vec2(-1.0, 2.0)) - turn(1.0))
			+ 0.8 * sin(dot(k, vec2(4.0, -3.0)) + turn(2.0) + 5.0) + 0.5 * sin(dot(k, vec2(9.0, 6.0)) - turn(2.0) + 1.0);
	return max(0.0, n * 3.2 - 1.0) * breathe;
}

// Ribbon at a spot on the moving water. calm thins it out, used to leave the lizard clear.
float ribbon(vec2 q, float calm) {
	vec4 f = texture(foam, q / TILE);
	float t = thin(q) + calm;
	return f.r * mix(1.0, smoothstep(t - 2.2, t + 1.6, f.b * 24.0), smoothstep(0.0, 1.2, t));
}

float calm_at(vec2 p) {
	float l = length((p - lizard) * vec2(0.80, 1.0));
	return 27.0 * smoothstep(620.0, 330.0, l);
}

void fragment() {
	vec2 p = UV * ART;
	vec2 go = travel();
	vec2 slow = vec2(sin(turn(1.0) + p.y * 0.0016), cos(turn(1.0) + p.x * 0.0013)) * 26.0 * sway;
	vec4 water = texture(TEXTURE, (p - slow) / ART);
	vec2 bent = swell(p);
	vec2 q = p + go - bent;                         // the water slides the opposite way to the lizard
	float g = (texture(grain, q / 420.0).r - 0.5) * 6.0 * (water.a * 255.0 - 10.0) / 20.0 / 255.0;
	vec3 col = water.rgb + g * vec3(1.2, 1.0, 0.8);
	// soft bands of light carried along by the water
	vec2 k = TAU * (p + go) / TILE;
	float glow = sin(dot(k, vec2(3.0, 1.0)) + 0.6 * sin(dot(k, vec2(-1.0, 2.0)))) * sin(dot(k, vec2(-2.0, 3.0)) + 0.7);
	col *= 1.0 + 0.055 * glow;
	// shadow of the ribbon that floats above this spot, a little closer or further as the water lifts
	vec2 s = p - CAST * (1.0 + 0.08 * sin(turn(2.0) + p.x * 0.0017 + 0.9));
	vec2 bend = vec2(5.0, 3.0) * sin(dot(p, vec2(0.011, 0.017)) + turn(3.0)) * sway;
	float shade = ribbon(s + go - swell(s) - bend, calm_at(s));
	col *= mix(vec3(1.0), vec3(0.72, 0.845, 0.862), shade * 0.95);
	col = mix(col, ribbon_color, ribbon(q, calm_at(p)));
	COLOR = vec4(col, 1.0);
}
