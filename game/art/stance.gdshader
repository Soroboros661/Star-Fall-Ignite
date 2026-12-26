shader_type canvas_item;
uniform vec2 center;
uniform float bounce;
uniform float breath;
uniform float drift;
uniform float hair;
varying vec4 tint;
void vertex(){ tint = COLOR; }
void fragment(){
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	vec2 d = p-center;
	float chest = 1.0-smoothstep(0.35,1.0,length(d/vec2(87.,78.)));
	float upper = 1.0-smoothstep(330.,870.,p.y);
	float cape = smoothstep(380.,690.,p.y)*(1.0-smoothstep(690.,980.,p.y));
	p.y -= bounce*chest + upper*breath;
	float locks = 1.0-smoothstep(0.15,1.0,length((d+vec2(128.,55.))/vec2(112.,120.)));
	p.x -= hair*locks;
	p.x -= drift*cape*(1.0-smoothstep(-180.,-65.,d.x));
	COLOR = tint * texture(TEXTURE,p*TEXTURE_PIXEL_SIZE);
}
