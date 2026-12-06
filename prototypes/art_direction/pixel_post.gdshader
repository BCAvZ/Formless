// "Pixel art" variant of the post pass: snap to a coarse grid and reduce colours.
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform float pixel = 5.0;      // screen pixels per art pixel
uniform float levels = 10.0;    // colour steps per channel
void fragment() {
	vec2 res = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 uv = (floor(SCREEN_UV * res / pixel) + 0.5) * pixel / res;
	vec3 c = texture(screen, uv).rgb;
	c = pow(c, vec3(1.0 / 2.2));
	c = floor(c * levels + 0.5) / levels;
	COLOR = vec4(pow(c, vec3(2.2)), 1.0);
}
