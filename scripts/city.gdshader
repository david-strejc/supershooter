shader_type spatial;
render_mode unshaded;
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 fog : source_color;
varying vec3 world;
varying flat vec2 cell;

void vertex() {
    world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
    cell = vec2(mod(UV2.x,4.0),floor(UV2.x*0.25));
}
void fragment() {
    vec2 uv = UV;
    if (cell == vec2(1.0,3.0)) uv.y = fract(uv.y*2.0-TIME*0.56);
    vec3 surface = texture(atlas,(cell+0.013+uv*0.974)*0.25).rgb;
    float sun = max(0.0,dot(NORMAL, normalize(vec3(0.68,0.64,0.48))));
    float rim = pow(1.0-abs(dot(NORMAL,VIEW)),3.0);
    vec3 paint = surface * (vec3(0.36,0.43,0.54)+sun*vec3(0.8,0.64,0.42));
    if (UV2.y>0.5) paint += surface*smoothstep(0.38,0.9,max(surface.r,surface.b))*(0.37+0.09*sin(TIME*3.0+world.x));
    float haze = clamp(0.22+(-world.z-14.0)*0.015+(3.0-world.y)*0.018,0.25,0.81);
    float sunbeam = pow(max(0.0,cos(world.x*0.37-world.y*0.19)),6.0);
    ALBEDO = mix(paint+rim*0.12,fog,haze)+fog*sunbeam*0.072;
}
