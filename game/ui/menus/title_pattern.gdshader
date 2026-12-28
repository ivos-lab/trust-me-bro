shader_type canvas_item;

// Two-plane diagonal parallax backdrop with a subtle edge vignette for menu screens.
uniform sampler2D pattern_texture : filter_linear, repeat_enable;
uniform vec2 tile_size_px = vec2(320.0, 320.0);
// Defaults to STYLE.md Dark purple (#38237A), matching title_pattern.svg on MainMenu.
uniform vec3 motif_tint : source_color = vec3(0.219608, 0.137255, 0.478431);

// Far plane: smaller motif scale, softer alpha, slower steady northeast drift.
uniform float far_scale : hint_range(0.25, 2.0) = 0.68;
uniform float far_alpha : hint_range(0.0, 1.0) = 0.15;
uniform vec2 far_drift_px_per_sec = vec2(5.6, -4.2);
uniform vec2 far_phase_uv = vec2(0.37, 0.61);

// Near plane: full tile scale, crisper alpha, faster steady northeast drift.
uniform float near_alpha : hint_range(0.0, 1.0) = 0.34;
uniform vec2 near_drift_px_per_sec = vec2(12.0, -9.0);

// Subtle corner vignette toward STYLE.md Dark purple (#38237A).
uniform vec3 vignette_color : source_color = vec3(0.220, 0.137, 0.478);
uniform float vignette_strength : hint_range(0.0, 0.5) = 0.22;

varying vec2 local_pos_px;

void vertex() {
	local_pos_px = VERTEX;
}

vec3 tint_motif(vec4 sample_col, vec3 base_col) {
	// title_pattern.svg paints motifs in #38237A and inner cutouts in #5129B5.
	float cutout = clamp((sample_col.b - 0.47843137) / 0.23137255, 0.0, 1.0);
	return mix(motif_tint, base_col, cutout);
}

void fragment() {
	vec3 base_col = COLOR.rgb;
	vec3 col = base_col;

	vec2 far_tile_px = tile_size_px * max(far_scale, 0.01);
	vec2 far_offset_uv = fract((far_drift_px_per_sec * TIME) / far_tile_px);
	vec2 far_uv = local_pos_px / far_tile_px + far_phase_uv - far_offset_uv;
	vec4 far_motif = texture(pattern_texture, far_uv);
	col = mix(col, tint_motif(far_motif, base_col), far_motif.a * far_alpha);

	vec2 near_offset_uv = fract((near_drift_px_per_sec * TIME) / tile_size_px);
	vec2 near_uv = local_pos_px / tile_size_px - near_offset_uv;
	vec4 near_motif = texture(pattern_texture, near_uv);
	col = mix(col, tint_motif(near_motif, base_col), near_motif.a * near_alpha);

	float corner_dist = length((UV - vec2(0.5)) * 2.0) * 0.70710678;
	float vignette = smoothstep(0.35, 1.0, corner_dist) * vignette_strength;
	col = mix(col, vignette_color, vignette);

	COLOR = vec4(col, COLOR.a);
}
