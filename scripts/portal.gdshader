shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D vortex : source_color, filter_linear_mipmap;
uniform bool opened;
void fragment() {
    vec2 p = UV - 0.5;
    float r = length(p);
    if (r > 0.5) discard;
    float a = atan(p.y,p.x) + TIME * (opened ? 2.4 : 0.29) - r*2.0;
    vec3 surface = texture(vortex, vec2(cos(a),sin(a))*r+0.5).rgb;
    float edge = smoothstep(0.39,0.5,r);
    ALBEDO = opened ? surface + vec3(0.1,0.8,1.0)*edge : vec3(0.23,0.06,0.13)*(0.35+surface.g)+vec3(0.81,0.09,0.03)*edge;
}
