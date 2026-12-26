shader_type canvas_item;
// Turns a picture into dust, row by row from the top.

uniform float progress : hint_range(0.0, 1.0) = 0.0;
// Size of one grain in pixels of the texture.
uniform float grain = 10.0;
// How ragged the edge is, as a part of the height.
uniform float raggedness = 0.25;

void fragment() {
	vec2 cell = floor(UV / TEXTURE_PIXEL_SIZE / grain);
	float noise = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
	float distance_to_edge = UV.y + noise * raggedness - progress * (1.0 + raggedness);
	COLOR.a *= step(0.0, distance_to_edge + step(progress, 0.0));
	// The last grains before the edge glow white.
	COLOR.rgb = mix(COLOR.rgb, vec3(1.0), step(distance_to_edge, 0.05) * step(0.001, progress));
}
