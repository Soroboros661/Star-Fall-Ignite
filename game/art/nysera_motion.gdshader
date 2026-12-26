shader_type canvas_item;
#include "res://art/face.gdshaderinc"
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
    bool closeup = TEXTURE_PIXEL_SIZE.x < 0.0009;
    vec2 midpoint = closeup ? vec2(0.626,0.595) : vec2(0.55,0.235);
    vec2 reach = closeup ? vec2(0.159,0.119) : vec2(0.109,0.065);
    float spacing = closeup ? 0.138 : 0.078;
    vec2 pair = vec2(abs(uv.x-midpoint.x),uv.y-midpoint.y);
    float torso = region(pair,vec2(spacing,0.0),reach);
    float cloth = region(uv,vec2(0.25,0.72),vec2(0.22,0.20));
    uv.x -= hair_motion*hair + cloth_motion*cloth;
    uv.y -= torso_motion*torso;
    vec2 unit = TEXTURE_PIXEL_SIZE;
#define FACE_SOURCE TEXTURE
#include "res://art/apply_face.gdshaderinc"
    COLOR = face_color;
}
