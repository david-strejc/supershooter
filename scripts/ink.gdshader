shader_type spatial;
render_mode unshaded, cull_front;
uniform float weight = 3.6;
uniform vec3 ink = vec3(0.036,0.034,0.086);
void vertex() {
    vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
    vec3 dir = MODELVIEW_NORMAL_MATRIX * NORMAL;
    clip.xy += dir.xy * weight * clip.w / VIEWPORT_SIZE;
    clip.z -= 0.00002 * clip.w;
    POSITION = clip;
}
void fragment() { ALBEDO = ink; }
