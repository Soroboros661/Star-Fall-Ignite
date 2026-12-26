shader_type canvas_item;
#include "res://art/face.gdshaderinc"

uniform vec4 chest : source_color = vec4(0.);
uniform vec4 leggings : source_color = vec4(0.);
uniform vec4 feet : source_color = vec4(0.);
uniform vec2 center = vec2(0.52,0.245);
uniform vec3 lobes = vec3(0.078,0.118,0.064);
uniform float matte = 0.12;
uniform float bounce;
uniform float lift;
uniform float sway;
uniform float drift;
uniform vec4 bounds = vec4(0.,0.,1.,1.);
varying vec4 tint;

void vertex() { tint = COLOR; }
void fragment() {
	vec2 scale = bounds.zw - bounds.xy;
	vec2 p = (UV-bounds.xy)/scale;
	float high = 1.0-smoothstep(0.18,0.72,p.y);
	vec2 local = vec2(abs(p.x-center.x)-lobes.x,p.y-center.y);
	float body = 1.0-smoothstep(0.36,1.0,length(local/lobes.yz));
	float outer = smoothstep(0.09,0.34,abs(p.x-center.x));
	float cloak = smoothstep(0.52,0.65,p.y)*(1.0-smoothstep(0.80,0.99,p.y));
	p.x -= lift*0.34*high + sway*outer*high + drift*cloak*outer;
	p.y -= lift*high + bounce*body;
	vec2 uv = bounds.xy+p*scale;
	vec2 unit = TEXTURE_PIXEL_SIZE;
#define FACE_SOURCE TEXTURE
#include "res://art/apply_face.gdshaderinc"
	vec4 color = face_color;
	vec4 fabric = mix(chest,leggings,smoothstep(0.416,0.48,p.y));
	fabric = mix(fabric,feet,smoothstep(0.70,0.755,p.y));
	float value = dot(color.rgb,vec3(0.24,0.63,0.13));
	float amount = smoothstep(0.207,0.288,p.y)*fabric.a;
	vec3 dyed = value*(0.31+1.25*fabric.rgb)+vec3(0.22)*smoothstep(0.55,0.9,value);
	color.rgb = mix(color.rgb,dyed,amount*0.83);
	color.a = smoothstep(matte, max(0.94,matte+0.041),color.a);
	COLOR = color*tint;
}
