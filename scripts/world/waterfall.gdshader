// A waterfall on a flat quad (UV y runs top to bottom): streaks of white
// water sliding down over teal, soft at the sides, with foam at the foot.
// Worked out from UV and time, so there's no texture to download.
shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_opaque;

uniform vec4 water : source_color = vec4(0.36, 0.78, 0.82, 1.0);
uniform vec4 foam : source_color = vec4(0.94, 0.99, 1.0, 1.0);
uniform float speed = 0.55;

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	// Columns of streaks, each moving at its own pace.
	float columns = 18.0;
	float col = floor(uv.x * columns);
	float pace = speed * (0.8 + 0.5 * hash(col));
	float flow = fract(uv.y * 2.2 - TIME * pace + hash(col + 7.0));
	float streak = smoothstep(0.55, 0.95, flow) * (0.5 + 0.5 * hash(col + 3.0));
	float bubble = smoothstep(0.86, 1.0, uv.y);
	vec3 col_rgb = mix(water.rgb, foam.rgb, clamp(streak * 0.8 + bubble + 0.12 * sin(uv.y * 30.0 - TIME * 6.0), 0.0, 1.0));
	ALBEDO = col_rgb;
	// Fade at the sides and a little at the lip.
	float side = smoothstep(0.0, 0.12, uv.x) * smoothstep(1.0, 0.88, uv.x);
	ALPHA = side * smoothstep(0.0, 0.05, uv.y) * 0.92;
}
