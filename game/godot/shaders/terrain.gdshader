shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D source_dirt : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 world_pos;
varying vec3 ground_tint;

float hash(vec2 p) {
    return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}
float noise2(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f*f*(3.0-2.0*f);
    return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),
               mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),u.x),u.y);
}
void vertex() {
    world_pos = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
    ground_tint = COLOR.rgb;
}
void fragment() {
    vec2 p = world_pos.xz;
    // Break the visible 64-pixel source texture repetition with layered
    // world-space colour and grit. No additional external asset dependency.
    float broad = noise2(p*0.13);
    float grit = noise2(p*9.5);
    float fine = noise2(p*32.0);
    vec3 dirt = texture(source_dirt,p*0.31).rgb;
    vec3 second = texture(source_dirt,vec2(p.y,-p.x)*0.57+vec2(0.37)).rgb;
    vec3 detail = mix(dirt,second,broad);
    ALBEDO = ground_tint * (0.66+detail*0.58) * (0.82+broad*0.25+grit*0.11+fine*0.07);
    ROUGHNESS = 0.95;
    SPECULAR = 0.12;
}
