shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Exact MIT R21 native head maps. No vertex displacement, vertex color, recolor, fake light, or albedo embossing.
uniform sampler2D original_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D original_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D authored_specular : filter_linear_mipmap, repeat_enable;
void fragment() {
    ALBEDO = texture(original_albedo, UV).rgb;
    NORMAL_MAP = texture(original_normal, UV).rgb;
    NORMAL_MAP_DEPTH = 1.0;
    METALLIC = 0.0;
    // Original artistic variation, not measured BRDF. Cheek median 35/255; approx skin F0 for IOR 1.4.
    float relative_spec = clamp(texture(authored_specular, UV).r * (255.0 / 35.0), 0.65, 1.35);
    float reflectance = 0.027777778 * relative_spec;
    ROUGHNESS = 0.53;
    // Exact native source eye island (146 eye vertices and 252 triangles, no non-eye overlap).
    // Existing shell, iris and source maps unchanged: narrow glossy approximation only, not measured eye roughness.
    bool eye = UV.x >= 0.205 && UV.x <= 0.322 && UV.y >= 0.873 && UV.y <= 0.991;
    if (eye) {
        reflectance = 0.025042796;
        ROUGHNESS = 0.23;
    }
    // Godot 4.8 GLES3 F0 implementation: dielectric = 0.16 * specular * specular.
    SPECULAR = sqrt(reflectance / 0.16);
}
