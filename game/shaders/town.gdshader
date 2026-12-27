shader_type canvas_item;
// A town's picture lying on the world map. It fades out towards a rounded
// border, so it has no edge (the same curve as Vraki Atlas's Detailed View,
// fade() in its src/atlas/towns.ts), and its pixels stay crisp at any zoom.

// The picture is drawn in summer. Its greens go to the colour that the map's
// have around it in the season (Skies.green()): the one it is, the one that
// comes, and how far the turn is. The same sum as wear() in Vraki Atlas's
// src/atlas/seasons.ts.
uniform vec4 season = vec4(0.0);
uniform vec4 season_next = vec4(0.0);
uniform float turned = 0.0;

vec3 dyed(vec3 c, vec4 to) {
	float green = clamp((c.g - max(c.r, c.b)) * 255.0 / 30.0, 0.0, 1.0);
	float shade = pow(dot(c, vec3(0.3, 0.59, 0.11)) * 255.0 / 107.0, 0.7);
	return mix(c, min(to.rgb * shade, vec3(1.0)), to.a * green);
}

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 at = UV * size;
	// How many of the picture's pixels one of the screen's covers.
	vec2 step_ = max(fwidth(at), vec2(0.0001));
	vec2 edge = floor(at + 0.5);
	vec2 crisp = edge + clamp((at - edge) / min(step_, vec2(1.0)), -0.5, 0.5);
	vec4 c = textureGrad(TEXTURE, crisp / size, dFdx(UV), dFdy(UV));
	c.rgb = mix(dyed(c.rgb, season), dyed(c.rgb, season_next), turned);
	vec2 d = abs(UV * 2.0 - 1.0);
	float out_ = pow(d.x * d.x * d.x * d.x + d.y * d.y * d.y * d.y, 0.25);
	COLOR = vec4(c.rgb, c.a * smoothstep(0.0, 0.32, 1.0 - out_) * COLOR.a);
}
