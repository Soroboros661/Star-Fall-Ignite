shader_type canvas_item;

uniform vec2 center = vec2(0.52,0.245);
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
	float body = 1.0-smoothstep(0.24,1.0,length((p-center)/vec2(0.193,0.095)));
	float outer = smoothstep(0.09,0.34,abs(p.x-center.x));
	float cloak = smoothstep(0.27,0.62,p.y)*(1.0-smoothstep(0.80,0.99,p.y));
	p.x -= lift*0.34*high + sway*outer*high + drift*cloak*outer;
	p.y -= lift*high + bounce*body;
	vec4 color = texture(TEXTURE,bounds.xy+p*scale);
	color.a = smoothstep(0.12,0.94,color.a);
	COLOR = color*tint;
}
