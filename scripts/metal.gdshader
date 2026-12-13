shader_type spatial;
render_mode cull_disabled, depth_draw_never;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest;
uniform sampler2D plates : source_color, filter_linear_mipmap_anisotropic;
uniform float wetness = 0.21;

// Trace the reflected ray through the opaque depth buffer, with a cubeless
// fallback to the painted deck wherever there is no visible intersection.
void fragment() {
    vec3 n = normalize(NORMAL);
    vec3 ray = reflect(-VIEW, n);
    vec3 origin = VERTEX + n*0.042;
    vec3 reflection = vec3(0.0);
    float hit = 0.0;
    for (int i=1;i<=18;i++) {
        float t = float(i);
        vec3 sample_point = origin+ray*(0.056*t+0.013*t*t);
        vec4 clip = PROJECTION_MATRIX*vec4(sample_point,1.0);
        vec2 st = clip.xy/clip.w*0.5+0.5;
        if (min(st.x,st.y)<0.0 || max(st.x,st.y)>1.0) break;
        float z = textureLod(depth_map,st,0.0).r;
        vec4 pos = INV_PROJECTION_MATRIX*vec4(st*2.0-1.0,z*2.0-1.0,1.0);
        float delta = pos.z/pos.w-sample_point.z;
        if (delta>0.0 && delta<0.24+0.025*t) {
            reflection = textureLod(screen,st,0.6).rgb;
            hit = 1.0-t/23.0;
            break;
        }
    }
    vec3 base = texture(plates,UV).rgb;
    float blend = wetness*hit*(0.35+0.65*smoothstep(0.04,0.48,base.r));
    ALBEDO = base*(1.0-blend);
    EMISSION = reflection*blend;
    ROUGHNESS = 0.53;
    SPECULAR = 0.28;
}
