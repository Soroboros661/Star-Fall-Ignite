shader_type canvas_item;
// Redraw the painted knuckles over the central part of a physical grip.
varying vec2 local;
uniform vec2 extent;
void vertex() {
	local = VERTEX/extent;
}
void fragment() {
	vec4 skin = COLOR;
	float edge = smoothstep(0.75,1.,length(local / vec2(0.46,0.46)));
	COLOR = vec4(skin.rgb,skin.a*(1.0-edge));
}
