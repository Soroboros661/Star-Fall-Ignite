shader_type canvas_item;
uniform float hair_motion = 0.0;
uniform float torso_motion = 0.0;
uniform float cloth_motion = 0.0;
float region(vec2 uv, vec2 center, vec2 radius) {
    vec2 p = (uv-center)/radius;
    return 1.0-smoothstep(0.25,1.0,length(p));
}
void fragment() {
    vec2 uv = UV;
    float hair = region(uv,vec2(0.25,0.29),vec2(0.22,0.20));
    float torso = region(uv,vec2(0.59,0.21),vec2(0.12,0.065));
    float cloth = region(uv,vec2(0.25,0.72),vec2(0.22,0.20));
    uv.x -= hair_motion*hair + cloth_motion*cloth;
    uv.y -= torso_motion*torso;
    COLOR = texture(TEXTURE,clamp(uv,vec2(0.0),vec2(1.0)));
}
