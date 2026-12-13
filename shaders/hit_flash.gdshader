shader_type canvas_item;
// White hit flash for Aether's sprite layer (Milestone 6).
// flash = 0 keeps the original colours, 1 turns every visible pixel white.
// Alpha is untouched, so the silhouette and invulnerability blink stay intact.

uniform float flash : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	c.rgb = mix(c.rgb, vec3(1.0), flash);
	COLOR = c;
}
