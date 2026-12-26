// Keep texture samples in fragment() so the headless and GLES shader
// compilers use the original texture sampler. Requires uv and unit.
vec4 face_color = texture(FACE_SOURCE,uv);
{
	vec2 px = uv/unit;
	if (blink>0.001 && eye_l.z>0.0) {
		vec4 eye = (distance(px,eye_l.xy)<distance(px,eye_r.xy)) ? eye_l : eye_r;
		if (distance(px,eye.xy)<eye.z*1.65) {
			vec4 lid_sample = eyedrop(px,eye);
			face_color = eyelid(face_color,texture(FACE_SOURCE,lid_sample.zw*unit).rgb,lid_sample.xy);
		}
	}
	if (talk>0.001 && lips.z>0.0 && distance(px,lips.xy)<lips.z*1.32) {
		vec2 p = face_axis(px-lips.xy)/lips.z;
		float taper = max(0.,1.-p.x*p.x);
		float opening = talk*0.40*taper;
		// Lower lip and a small patch of the chin follow the opening.
		float jaw = opening*smoothstep(-0.09,0.19,p.y)*(1.0-smoothstep(0.32,0.92,p.y));
		face_color = texture(FACE_SOURCE,uv-vec2(-tilt.y,tilt.x)*unit*lips.z*jaw);
		float h = p.y+0.105*p.x*p.x+opening*0.22;
		float arc = smoothstep(-0.07,0.035,h)*(1.0-smoothstep(opening-0.04,opening+0.055,h));
		vec3 inside = mix(vec3(0.17,0.042,0.067),vec3(0.66,0.18,0.25),smoothstep(opening*0.61,opening+0.02,h));
		inside = mix(inside,vec3(0.98,0.84,0.75),smoothstep(0.19,0.34,opening)*(1.0-smoothstep(0.045,0.12,h)));
		face_color.rgb = mix(face_color.rgb,inside,arc*smoothstep(0.01,0.13,opening));
	}
}
