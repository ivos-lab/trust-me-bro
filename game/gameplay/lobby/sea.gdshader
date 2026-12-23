shader_type canvas_item;

// Repeats one animated sea tile across the whole rectangle and drifts it left,
// so the ship looks like it sails to the right.

uniform sampler2D sheet : source_color, filter_linear, repeat_disable;
uniform vec2 grid = vec2(8.0, 6.0);
uniform float frames_per_sec = 8.0;
uniform float tile_size_px = 1024.0;
uniform float drift_px_per_sec = 60.0;

varying vec2 sea_position;

void vertex() {
	sea_position = VERTEX;
}

void fragment() {
	float frame = floor(mod(TIME * frames_per_sec, grid.x * grid.y));
	vec2 cell = vec2(mod(frame, grid.x), floor(frame / grid.x));
	float drift = mod(TIME * drift_px_per_sec, tile_size_px);
	vec2 tile_uv = fract((sea_position + vec2(drift, 0.0)) / tile_size_px);
	// Stay half a pixel inside the cell, so neighboring frames never bleed in.
	vec2 half_pixel = 0.5 * grid / vec2(textureSize(sheet, 0));
	tile_uv = clamp(tile_uv, half_pixel, 1.0 - half_pixel);
	COLOR = texture(sheet, (cell + tile_uv) / grid);
}
