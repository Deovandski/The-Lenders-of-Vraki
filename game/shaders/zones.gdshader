shader_type canvas_item;
// Colours the world map zone by zone. TEXTURE is world/zones.png: the grey of
// a pixel is a zone's place in world.json's list, plus one (tools/world.ts).
// So a border Deovandski moves on the map moves here at the next build.

const int MOST = 64;
uniform vec4 colors[MOST];
uniform float border = 0.55;

int zone_at(sampler2D zones, vec2 uv) {
	return int(round(texture(zones, uv).r * 255.0));
}

void fragment() {
	int z = zone_at(TEXTURE, UV);
	vec4 c = z > 0 && z <= MOST ? colors[z - 1] : vec4(0.0);
	float edge = 0.0;
	for (int i = 0; i < 4; i++) {
		vec2 step_ = i == 0 ? vec2(1.0, 0.0) : i == 1 ? vec2(-1.0, 0.0) : i == 2 ? vec2(0.0, 1.0) : vec2(0.0, -1.0);
		int n = zone_at(TEXTURE, UV + step_ * TEXTURE_PIXEL_SIZE);
		vec4 other = n > 0 && n <= MOST ? colors[n - 1] : vec4(0.0);
		if (distance(other, c) > 0.01) edge = 1.0;
	}
	COLOR = vec4(c.rgb * (1.0 - 0.45 * edge), c.a > 0.0 ? mix(c.a, border + 0.3, edge) : 0.0);
}
