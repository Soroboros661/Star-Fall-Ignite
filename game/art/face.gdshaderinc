// Local coordinates keep eyelids and the jaw aligned with a turned head.
// Centers and radii are in source pixels, even when drawn through an atlas.
uniform vec4 eye_l;
uniform vec4 eye_r;
uniform vec3 lips;
uniform vec2 tilt = vec2(1.,0.);
uniform float blink;
uniform float talk;

vec2 face_axis(vec2 delta) {
	return vec2(dot(delta,tilt),dot(delta,vec2(-tilt.y,tilt.x)));
}

vec4 eyedrop(vec2 pixel, vec4 eye) {
	vec2 p = face_axis(pixel-eye.xy)/eye.zw;
	vec2 cheek = eye.xy + vec2(-tilt.y,tilt.x)*eye.w*1.49 + tilt*eye.z*p.x*0.43;
	return vec4(p,cheek);
}

vec4 eyelid(vec4 base, vec3 skin, vec2 p) {
	float curve = max(0.0,1.0-p.x*p.x);
	float edge = mix(-1.04,0.56,blink)*curve;
	float mask = (1.0-smoothstep(0.98,1.23,abs(p.x))) *
		(1.0-smoothstep(0.95,1.34,abs(p.y)*mix(1.55,1.0,curve)));
	// Extend the lid with the actor's own cheek colour, including blue or
	// non-human skin. Blend at the edges to preserve brows and spectacles.
	vec3 tone = skin*(0.89+0.12*p.y);
	float cover = 1.0-smoothstep(edge-0.1,edge+0.25,p.y-0.46*blink);
	float line = 1.0-smoothstep(0.08,0.32,abs(p.y-edge));
	base.rgb = mix(base.rgb,tone,cover*mask*smoothstep(0.,0.33,blink));
	base.rgb = mix(base.rgb,vec3(0.09,0.032,0.08),line*mask*smoothstep(0.,0.38,blink));
	return base;
}
