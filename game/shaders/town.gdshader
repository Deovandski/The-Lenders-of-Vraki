shader_type canvas_item;
// A town's picture lying on the world map. It fades out towards a rounded
// border, so it has no edge (the same curve as Vraki Atlas's Detailed View,
// fade() in its src/atlas/towns.ts), and its pixels stay crisp at any zoom.

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 at = UV * size;
	// How many of the picture's pixels one of the screen's covers.
	vec2 step_ = max(fwidth(at), vec2(0.0001));
	vec2 edge = floor(at + 0.5);
	vec2 crisp = edge + clamp((at - edge) / min(step_, vec2(1.0)), -0.5, 0.5);
	vec4 c = textureGrad(TEXTURE, crisp / size, dFdx(UV), dFdy(UV));
	vec2 d = abs(UV * 2.0 - 1.0);
	float out_ = pow(d.x * d.x * d.x * d.x + d.y * d.y * d.y * d.y, 0.25);
	COLOR = vec4(c.rgb, c.a * smoothstep(0.0, 0.32, 1.0 - out_) * COLOR.a);
}
