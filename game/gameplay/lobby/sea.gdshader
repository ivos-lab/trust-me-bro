shader_type canvas_item;

// Repeats one still sea tile across the whole rectangle and drifts it left,
// so the ship looks like it sails to the right. Slow swells bend the tile,
// so the waves rise and fall without extra frames.

uniform sampler2D sea_tile : source_color, filter_linear, repeat_enable;
uniform float tile_size_px = 1024.0;
uniform float drift_px_per_sec = 60.0;
uniform float swell_px = 14.0;

varying vec2 sea_position;

void vertex() {
	sea_position = VERTEX;
}

void fragment() {
	vec2 position = sea_position;
	position.x += mod(TIME * drift_px_per_sec, tile_size_px);
	vec2 swell = vec2(
		sin(sea_position.y * 0.011 + TIME * 0.9) + 0.5 * sin(sea_position.x * 0.017 - TIME * 1.3),
		sin(sea_position.x * 0.009 + TIME * 1.1) + 0.5 * sin(sea_position.y * 0.019 + TIME * 1.6)
	);
	COLOR = texture(sea_tile, (position + swell * swell_px) / tile_size_px);
}
