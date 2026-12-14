shader_type spatial;
render_mode unshaded;
uniform vec4 pigment : source_color;
uniform sampler2D patina : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D stone : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 haze_color : source_color;
uniform bool rock;
uniform bool night;
uniform bool portrait;
uniform sampler2D face_front : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D illustration : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 map_rect;
uniform vec4 crop;
varying vec3 local;
void vertex() { local = VERTEX; }
void fragment() {
    vec3 n = normalize(NORMAL);
    float light = dot(n, normalize(vec3(-0.49, 0.79, 0.57)));
    vec3 tone = mix(vec3(0.47, 0.39, 0.58), vec3(0.84,0.77,0.84), step(0.1,light));
    tone = mix(tone,vec3(1.09,1.04,0.97),step(0.42,light));
    vec2 p = local.xy + local.z * vec2(0.72,0.42);
    float scuff = fract(sin(dot(floor(p*vec2(13.0,170.0)),vec2(5.3,18.1))) * 1543.49);
    float hatch = step(0.77,fract(dot(p,vec2(16.0,10.0)))) * (1.0-step(0.32,light));
    vec3 col = pigment.rgb * tone * (1.0-0.31*hatch-0.45*step(0.986,scuff));
    if (dot(n,VIEW)<0.20) col *= 0.25;
    float rust = texture(patina, p*0.29).r;
    ALBEDO = col * (0.69 + rust*0.55);
    if (map_rect.z != 0.0) {
        vec2 st = (local.xy - map_rect.xy) * vec2(1.0, -1.0) / map_rect.zw + 0.5;
        vec4 paint = texture(illustration, crop.xy + clamp(st, 0.0, 1.0)*crop.zw);
        if (portrait) {
            // Wrap the second view around the bridge of the nose and the far lens.
            vec4 front = texture(face_front,vec2(0.5-local.z/0.61,(2.12-local.y)/0.574));
            paint = mix(paint,front,smoothstep(0.08,0.145,local.x)*front.a);
        }
        float opacity = smoothstep(0.06,0.50,paint.a);
        ALBEDO = mix(ALBEDO, paint.rgb*(0.68 + 0.39*tone), opacity);
    }
    if (rock) {
        ALBEDO = texture(stone, (local.xy+local.z*0.33)*vec2(0.16,-0.15)).rgb * tone;
        ALBEDO = mix(ALBEDO,vec3(0.94,0.61,0.47),0.31);
    }
    vec3 sun = night ? vec3(0.25,0.81,1.0) : vec3(1.0,0.66,0.24);
    float edge = smoothstep(0.39,0.93,dot(n, normalize(vec3(0.91,0.6,0.07))));
    ALBEDO = ALBEDO * (night ? vec3(0.82,0.91,1.05) : vec3(1.0,0.96,0.96)) + sun*edge*0.28;
    float rim = pow(1.0-clamp(dot(n,VIEW),0.0,1.0),3.0);
    float gleam = pow(max(dot(n,normalize(vec3(-0.45,0.52,0.73))),0.0),28.0);
    ALBEDO += vec3(0.50,0.94,1.0)*rim*smoothstep(0.12,0.82,-n.x)*0.46;
    ALBEDO += vec3(1.0,0.91,0.70)*gleam*0.22*smoothstep(0.25,0.74,ALBEDO.r+ALBEDO.g);
    float depth = -(MODEL_MATRIX * vec4(local,1.0)).z;
    float haze = smoothstep(9.0, 27.0, depth);
    float luma = dot(ALBEDO, vec3(0.299,0.587,0.114));
    ALBEDO = mix(ALBEDO,vec3(luma)*vec3(0.76,0.84,0.91),haze*0.46);
    ALBEDO = mix(ALBEDO, haze_color,haze*0.67);
}
