shader_type spatial;
render_mode unshaded, cull_disabled;

// Vertex alpha marks dyeable fabric. Metal trim stays gold in every outfit.
uniform vec4 dye : source_color = vec4(1.0);
varying vec3 pigment;
void vertex() {
	vec3 n = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec3 eye = normalize(MODELVIEW_NORMAL_MATRIX*NORMAL);
	float light = dot(n, normalize(vec3(0.55,0.8,0.22)));
	float band = 0.24*smoothstep(-0.22,-0.08,light)+0.23*smoothstep(0.32,0.76,light);
	float rim = pow(1.0-clamp(abs(eye.z),0.0,1.0),3.0);
	vec3 base = mix(COLOR.rgb,dye.rgb*COLOR.rgb,COLOR.a);
	pigment = base*(vec3(0.54,0.57,0.66)+vec3(1.11,0.98,0.76)*band)
		+ vec3(1.0,0.79,0.45)*rim*max(light,0.0)*0.41;
}
void fragment() {
	ALBEDO = OUTPUT_IS_SRGB ? pigment : pow(pigment,vec3(2.2));
}
