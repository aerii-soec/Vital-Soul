shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2D ground : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec4 plane; // projected far/near edge Y, far/near scale
uniform float focus_x = 320.0;
uniform vec4 void_color : source_color;
varying vec2 point;

void vertex() {
	point = VERTEX;
}

void fragment() {
	// Inverse of project_feet(). Use local coordinates so cutscene pans and
	// expanded viewports move the stage and its inhabitants together.
	float row = clamp((point.y - plane.x) / (plane.y - plane.x), 0.0, 1.0);
	float size = mix(plane.z, plane.w, row);
	float x = focus_x + (point.x - focus_x) / size;
	float y = 40.0 + 280.0 * row * plane.w / size;
	float side = min(x - 20.0, 620.0 - x);
	float back = plane.x - point.y;
	float front = point.y - plane.y;
	vec3 color = void_color.rgb;
	if (side >= 0.0 && back < 32.0) {
		// Extrude the existing border texture, retaining each room's palette.
		float light = 1.0;
		if (back > 0.0 || front > 0.0) {
			float h = back > 0.0 ? 32.0 - back : front;
			y = (back > 0.0 ? 40.0 : 304.0) + mod(h, 16.0);
			float seam = mod(x - 20.0 + 24.0 * floor(h / 16.0), 48.0);
			light = back > 0.0 ? mix(0.84, 0.40, h / 32.0) : mix(0.64, 0.16, h / 24.0);
			if (mod(h, 16.0) < 1.0 || seam < 1.5) light *= 0.52;
			if (h < 2.0) light *= 1.32;
		} else {
			float edge = min(side, y - 40.0);
			light = mix(0.80, 1.06, smoothstep(0.0, 0.65, row));
			light *= mix(0.62, 1.0, smoothstep(0.0, 40.0, edge));
			light *= 1.0 - 0.17 * smoothstep(0.80, 1.0, row);
		}
		vec2 uv = SCREEN_UV + (vec2(x, y) - point) * SCREEN_PIXEL_SIZE;
		if (all(equal(uv, clamp(uv, vec2(0.0), vec2(1.0))))) {
			color = textureLod(ground, uv, 0.0).rgb * light;
		}
	}
	COLOR = vec4(color, 1.0);
}
