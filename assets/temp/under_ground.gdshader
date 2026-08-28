shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

group_uniforms Texture_R;
uniform sampler2D tex_r : source_color, filter_linear_mipmap, repeat_enable;
uniform vec2 uv_scale_r = vec2(1.0, 1.0);

group_uniforms Texture_G;
uniform sampler2D tex_g : source_color, filter_linear_mipmap, repeat_enable;
uniform vec2 uv_scale_g = vec2(1.0, 1.0);

group_uniforms Texture_B;
uniform sampler2D tex_b : source_color, filter_linear_mipmap, repeat_enable;
uniform vec2 uv_scale_b = vec2(1.0, 1.0);

group_uniforms Texture_A;
uniform sampler2D tex_a : source_color, filter_linear_mipmap, repeat_enable;
uniform vec2 uv_scale_a = vec2(1.0, 1.0);

group_uniforms Material_Properties;
uniform float roughness : hint_range(0.0, 1.0) = 0.5;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;

void fragment() {
    // Sample all 4 textures with their individual UV scalings
    vec4 col_r = texture(tex_r, UV * uv_scale_r);
    vec4 col_g = texture(tex_g, UV * uv_scale_g);
    vec4 col_b = texture(tex_b, UV * uv_scale_b);
    vec4 col_a = texture(tex_a, UV * uv_scale_a);

    // Read the vertex color mask
    vec4 weights = COLOR;
    float total_weight = weights.r + weights.g + weights.b + weights.a;

    // Normalize weights to prevent brightness over-saturation
    weights = (total_weight > 0.001) ? (weights / total_weight) : vec4(1.0, 0.0, 0.0, 0.0);

    // Blend the textures according to normalized vertex color channels
    vec4 final_albedo = col_r * weights.r +
                        col_g * weights.g +
                        col_b * weights.b +
                        col_a * weights.a;

    ALBEDO = final_albedo.rgb;
    ROUGHNESS = roughness;
    METALLIC = metallic;
}