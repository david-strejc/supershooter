shader_type spatial;
render_mode cull_disabled, depth_draw_never;
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest;
uniform sampler2D plates : source_color, filter_linear_mipmap;
uniform float wetness = 0.21;
uniform vec4 casters[8];
uniform int caster_count;
uniform vec4 flare;
varying vec3 world;

void vertex() {
    world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}

// Trace towards the sun against moving sphere proxies. The source subtends
// a finite angle, so the penumbra widens as the courier leaves the deck.
float shadow_ray(vec3 point) {
    vec3 sun = normalize(vec3(0.61,1.0,-0.23));
    float shade = 0.0;
    for (int i=0; i<caster_count; i++) {
        vec3 delta = casters[i].xyz-point;
        float t = dot(delta,sun);
        if (t<=0.0 || t>6.0) continue;
        float d = length(delta-t*sun)-casters[i].w;
        float penumbra = 0.045+t*0.16;
        shade = max(shade,(1.0-smoothstep(-penumbra,penumbra,d))/(1.0+t*0.52));
    }
    return 1.0-0.8*shade;
}

void fragment() {
    vec3 n = normalize(NORMAL);
    vec3 ray = reflect(-VIEW, n);
    vec3 origin = VERTEX + n*0.042;
    vec3 reflection = vec3(0.0);
    float hit = 0.0;
    for (int i=1;i<=12;i++) {
        float t = float(i);
        vec3 sample_point = origin+ray*(0.05*t+0.034*t*t);
        vec4 clip = PROJECTION_MATRIX*vec4(sample_point,1.0);
        vec2 st = clip.xy/clip.w*0.5+0.5;
        if (min(st.x,st.y)<0.0 || max(st.x,st.y)>1.0) break;
        float z = textureLod(depth_map,st,0.0).r;
        vec4 pos = INV_PROJECTION_MATRIX*vec4(st*2.0-1.0,z*2.0-1.0,1.0);
        float delta = pos.z/pos.w-sample_point.z;
        if (delta>0.0 && delta<0.16+0.06*t) {
            reflection = textureLod(screen,st,0.0).rgb;
            hit = (1.0-t/18.0)*smoothstep(0.0,0.04,min(min(st.x,st.y),min(1.0-st.x,1.0-st.y)));
            break;
        }
    }
    vec3 base = texture(plates,UV).rgb;
    float blend = wetness*hit*(0.35+0.65*smoothstep(0.04,0.48,base.r));
    float shade = shadow_ray(world);
    vec3 to_light = flare.xyz-world;
    vec3 flash = flare.w<0.0 ? vec3(0.25,0.68,1.0) : vec3(1.0,0.46,0.10);
    ALBEDO = base*0.78*(1.0-blend)*shade;
    EMISSION = reflection*blend+flash*abs(flare.w)*1.6/(1.0+dot(to_light,to_light));
    ROUGHNESS = mix(0.56,0.19,wetness);
    SPECULAR = 0.28;
}
