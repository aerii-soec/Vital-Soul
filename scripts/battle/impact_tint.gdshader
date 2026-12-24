shader_type canvas_item;
render_mode unshaded;

uniform vec4 ink : source_color;

// Keep the actual sprite alpha, including cutouts and any death fade.
void fragment() {
	COLOR.rgb = mix(COLOR.rgb, ink.rgb, ink.a);
}
