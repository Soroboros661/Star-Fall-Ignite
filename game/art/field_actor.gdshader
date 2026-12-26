shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;
#include "res://art/face.gdshaderinc"
uniform sampler2D painting : source_color, filter_linear;
uniform vec2 unit;

void fragment() {
	vec2 uv = UV;
#define FACE_SOURCE painting
#include "res://art/apply_face.gdshaderinc"
	vec4 color = face_color;
	ALBEDO = color.rgb;
	ALPHA = color.a;
}
