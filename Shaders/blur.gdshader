shader_type canvas_item;
// Softens everything that was drawn behind this rectangle by averaging nine nearby pixels.
//
// Reading a blurred mipmap of the screen looks shorter, but `filter_linear_mipmap` makes the engine
// shrink the whole screen again and again in every frame.

uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float strength : hint_range(0.0, 1.0) = 1.0;
// Distance between the pixels at full strength, in pixels of the picture.
// With a fraction of one half every sample is already the average of two pixels.
uniform float spacing = 1.5;

// How far one pixel of the picture is in SCREEN_UV. The screen can be larger than the picture.
varying flat vec2 pixel;

void vertex() {
	mat4 to_screen = SCREEN_MATRIX * CANVAS_MATRIX;
	pixel = abs(vec2(to_screen[0][0], to_screen[1][1])) / 2.0;
}

void fragment() {
	vec2 step_size = strength * spacing * pixel;
	vec3 sum = vec3(0.0);
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			sum += texture(screen, SCREEN_UV + vec2(float(x), float(y)) * step_size).rgb;
		}
	}
	COLOR = vec4(sum / 9.0, 1.0);
}
