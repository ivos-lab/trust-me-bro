shader_type canvas_item;

// Blurs whatever was drawn before this node. 0 is sharp, and higher is blurrier.
uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float blur_amount : hint_range(0.0, 4.0) = 2.0;

void fragment() {
	COLOR = textureLod(screen_texture, SCREEN_UV, blur_amount);
}
