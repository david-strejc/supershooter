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
    vec3 light = normalize(vec3(0.68,0.64,0.48));
    float sun = max(0.0,dot(NORMAL,light));
    float rim = pow(clamp(1.0-abs(dot(NORMAL,VIEW)),0.0,1.0),3.0);
    vec3 paint = surface * (vec3(0.38,0.47,0.58)+sun*vec3(0.95,0.81,0.56));
    float glint = pow(max(0.0,dot(NORMAL,normalize(light+VIEW))),26.0);
    paint += vec3(1.0,0.86,0.53)*glint*0.53;
    if (UV2.y>0.5) paint += surface*smoothstep(0.38,0.9,max(surface.r,surface.b))*(0.37+0.09*sin(TIME*3.0+world.x));
    float haze = clamp(0.11+(-world.z-14.0)*0.011+(3.0-world.y)*0.024,0.12,0.7);
    float sunbeam = pow(max(0.0,cos(world.x*0.37-world.y*0.19+0.12*sin(TIME*0.27))),6.0);
    ALBEDO = mix(paint+rim*0.12,fog,haze)+fog*sunbeam*0.10;
}
