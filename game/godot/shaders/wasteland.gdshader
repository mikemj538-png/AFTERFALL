shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D source_color_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D road_mask : filter_linear_mipmap, repeat_disable;
uniform sampler2D asphalt_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_roughness : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_roughness : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool has_detail = false;
varying vec3 world_pos;
void vertex() {
    world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
    vec2 uv = clamp((world_pos.xz+vec2(2000.0))/4000.0,vec2(0.0),vec2(1.0));
    float road = smoothstep(0.17,0.85,texture(road_mask,uv).r);
    vec3 source = texture(source_color_map,uv).rgb;
    ALBEDO = source;
    ROUGHNESS = 0.9;
    METALLIC = 0.0;
    if (has_detail) {
        vec2 detail = world_pos.xz*0.27;
        vec3 soil = texture(dirt_albedo,detail).rgb;
        vec3 pavement = texture(asphalt_albedo,detail).rgb;
        ALBEDO = mix(source*mix(vec3(0.8),soil,0.35),pavement,road);
        NORMAL_MAP = mix(texture(dirt_normal,detail).rgb,texture(asphalt_normal,detail).rgb,road);
        NORMAL_MAP_DEPTH = 0.75;
        ROUGHNESS = mix(texture(dirt_roughness,detail).r,texture(asphalt_roughness,detail).r,road);
    } else {
        ALBEDO = mix(source,source*0.55,road);
    }
}
