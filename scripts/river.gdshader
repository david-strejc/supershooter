shader_type spatial;
render_mode unshaded;
uniform sampler2D current : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color;
varying vec2 river;

void vertex() {
    river = VERTEX.xz;
}

void fragment() {
    vec2 uv = river / vec2(19.0, 14.0);
    uv.x += TIME * 0.045 + 0.02 * sin(river.y * 1.8 + TIME);
    uv.y += 0.012 * sin(river.x * 0.86 - TIME);
    vec3 stream = texture(current, uv).rgb;
    float glint = texture(current, uv * 1.48 - vec2(TIME * 0.036, 0.0)).r;
    stream += vec3(0.37, 0.35, 0.27) * smoothstep(0.46, 0.86, glint);
    ALBEDO = tint.rgb * mix(stream, vec3(0.68, 0.79, 0.76), 0.52 * smoothstep(5.0, 15.0, -river.y));
}
