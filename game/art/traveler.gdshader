shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://art/face.gdshaderinc"

// The front of each modeled plate samples its own patch of the painted
// costume. At grazing angles the leather, hair and metal wrap around in 3D.
uniform vec4 dye : source_color = vec4(1.0);
uniform sampler2D painting : source_color, filter_linear_mipmap;
uniform vec4 window = vec4(0.0);
uniform vec4 region = vec4(0.0);
uniform float strength = 0.0;
uniform float film = 0.0;
uniform float mirror = 1.0;
varying vec3 pigment;
varying vec3 shade;
varying vec3 sample_at;
varying float cloth;
void vertex() {
	vec3 n = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec3 eye = normalize(MODELVIEW_NORMAL_MATRIX*NORMAL);
	float light = dot(n, normalize(vec3(0.55,0.8,0.22)));
	float band = 0.19*smoothstep(-0.29,0.08,light)+0.31*smoothstep(0.08,0.93,light);
	float rim = pow(1.0-clamp(abs(eye.z),0.0,1.0),3.0);
	vec3 base = mix(COLOR.rgb,dye.rgb*COLOR.rgb,COLOR.a);
	cloth = COLOR.a;
	shade = vec3(0.46,0.45,0.55)+vec3(1.23,1.07,0.91)*band;
	pigment = base*shade + vec3(1.0,0.79,0.45)*rim*max(light,0.0)*0.31;
	sample_at = vec3((vec2(mirror*VERTEX.x,-VERTEX.y)-window.xy)/max(window.zw,vec2(0.001)),NORMAL.z);
}
void fragment() {
	vec3 result = pigment;
	if (strength>0.0) {
		vec2 p = sample_at.xy;
		vec2 local = clamp(p,vec2(0.0),vec2(1.0));
		vec2 unit = 1.0/vec2(1024.,1536.);
		vec2 uv = (region.xy+local*region.zw)*unit;
#define FACE_SOURCE painting
#include "res://art/apply_face.gdshaderinc"
		vec4 texel = face_color;
		vec3 paint = OUTPUT_IS_SRGB ? texel.rgb : pow(max(vec3(0.0),texel.rgb),vec3(1.0/2.2));
		float edge = 1.0-smoothstep(0.40,0.51,max(abs(p.x-0.5),abs(p.y-0.5)));
		float front = smoothstep(0.05,0.73,sample_at.z);
		float amount = strength*texel.a*edge*mix(front,1.0,film);
		vec3 tinted = mix(paint,paint*(dye.rgb*0.94+vec3(0.28)),cloth*0.72);
		result = mix(result,tinted*(0.53+0.64*shade),amount);
	}
	ALBEDO = OUTPUT_IS_SRGB ? result : pow(max(result,vec3(0.0)),vec3(2.2));
}
