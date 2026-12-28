shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying vec3 world_pos;
uniform bool use_wasteland = false;
uniform sampler2D wasteland_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D asphalt_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_normal_gl : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_roughness : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_normal_gl : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_roughness : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_normal_gl : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_roughness : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dead_grass_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dead_grass_normal_gl : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dead_grass_roughness : filter_linear_mipmap_anisotropic, repeat_enable;

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float noise2(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    vec2 u = f*f*(3.0-2.0*f);
    return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),
               mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),u.x),u.y);
}
float segment_distance(vec2 p, vec2 a, vec2 b) {
    vec2 ab = b-a;
    return length(p-a-ab*clamp(dot(p-a,ab)/dot(ab,ab),0.0,1.0));
}
void vertex() {
    world_pos = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}
void fragment() {
    vec2 p = world_pos.xz;
    float broad = noise2(p*0.09);
    float edge = noise2(p*0.65);
    float core = 1.0-smoothstep(40.0,70.0,abs(p.y+10.0));
    float main_dist = segment_distance(p,vec2(0,-275),vec2(0,260));
    float asphalt = 1.0-smoothstep(3.4+core*2.5,4.6+core*2.5,main_dist+edge*0.28);
    float track = min(segment_distance(p,vec2(-210,-145),vec2(210,-145)),
                      segment_distance(p,vec2(-215,80),vec2(215,80)));
    track = min(track,segment_distance(p,vec2(-160,-145),vec2(-160,80)));
    track = min(track,segment_distance(p,vec2(160,-145),vec2(160,80)));
    float shoulder = 1.0-smoothstep(3.0,8.0,min(track,main_dist)+edge);
    float mud = smoothstep(0.45,0.75,broad)*(1.0-asphalt);
    float dirt = max(shoulder,smoothstep(0.25,0.68,edge)*0.6)*(1.0-asphalt)*(1.0-mud);
    float grass = max(0.0,1.0-asphalt-mud-dirt);
    vec4 w = vec4(asphalt,dirt,mud,grass);
    w /= max(dot(w,vec4(1.0)),0.001);
    vec2 u = p*0.33;
    ALBEDO = texture(asphalt_albedo,u).rgb*w.x + texture(dirt_albedo,u).rgb*w.y
           + texture(mud_albedo,u).rgb*w.z + texture(dead_grass_albedo,u).rgb*w.w;
    if (use_wasteland) {
        vec3 macro_color = texture(wasteland_albedo, clamp((p + vec2(300.0)) / 600.0, vec2(0.0), vec2(1.0))).rgb;
        // Source macro color on natural land; retain authored roads and PBR detail.
        float natural = (1.0-asphalt)*(1.0-shoulder);
        ALBEDO = mix(ALBEDO, macro_color * mix(vec3(0.8), ALBEDO, 0.30), natural*0.78);
    }
    NORMAL_MAP = texture(asphalt_normal_gl,u).rgb*w.x + texture(dirt_normal_gl,u).rgb*w.y
               + texture(mud_normal_gl,u).rgb*w.z + texture(dead_grass_normal_gl,u).rgb*w.w;
    NORMAL_MAP_DEPTH = 0.85;
    ROUGHNESS = clamp(texture(asphalt_roughness,u).r*w.x*0.58 + texture(dirt_roughness,u).r*w.y
                + texture(mud_roughness,u).r*w.z*0.75 + texture(dead_grass_roughness,u).r*w.w,0.16,1.0);
    // Soil, vegetation and asphalt are nonconductors.
    METALLIC = 0.0;
    SPECULAR = 0.45;
}
