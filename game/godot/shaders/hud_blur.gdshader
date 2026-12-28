shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_texture : hint_screen_texture, filter_linear, repeat_disable;
uniform vec4 charcoal : source_color = vec4(0.0549, 0.0627, 0.0667, 0.58);

void fragment() {
    // Small cross-shaped 4px box approximation. The tint is the same 58%
    // translucent charcoal as the standalone HUD; no gradient or shadow.
    vec2 px = SCREEN_PIXEL_SIZE * 2.0;
    vec3 scene = texture(screen_texture, SCREEN_UV).rgb * 0.40;
    scene += texture(screen_texture, SCREEN_UV + vec2(px.x, 0.0)).rgb * 0.15;
    scene += texture(screen_texture, SCREEN_UV - vec2(px.x, 0.0)).rgb * 0.15;
    scene += texture(screen_texture, SCREEN_UV + vec2(0.0, px.y)).rgb * 0.15;
    scene += texture(screen_texture, SCREEN_UV - vec2(0.0, px.y)).rgb * 0.15;
    COLOR = vec4(mix(scene, charcoal.rgb, charcoal.a), 1.0);
}
