shader_type canvas_item;
uniform float cutout = 0.0;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 texel = texture(TEXTURE, UV);
	// Keep the painted sword's bright edge while discarding its low-opacity matte.
	texel.a = mix(texel.a, smoothstep(0.55,0.9,texel.a), cutout);
	COLOR = tint * texel;
}
