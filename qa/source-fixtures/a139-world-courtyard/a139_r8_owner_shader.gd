extends RefCounted
## Exact generated Terrain3D1.1 owner shader edits. Preserve original height alpha,
## id_weight and world_normal calculations; only earth output color/normal/rough UV phase.
const MAIN_GROUP:String="group_uniforms general_uniforms;"
const VARYING_ANCHOR:String="varying vec3 v_camera_pos;"
const UV_UNIF:String="uniform highp sampler2DArray _texture_array_normal : hint_normal, FILTER_METHOD, repeat_enable;"
const EXTRA:String="""
uniform sampler2D r8_soil_mask : filter_linear, repeat_disable;
uniform bool r8_fix_earth_uv = false;
"""
const GATE:String="""
float r8_soil_gate(vec2 point) {
    vec2 uv = (point - vec2(-88.0, -76.0)) / vec2(12.0, 4.0);
    if (any(lessThan(uv, vec2(0.0))) || any(greaterThan(uv, vec2(1.0)))) return 0.0;
    return textureLod(r8_soil_mask, uv, 0.0).r;
}
"""
const PBR_WEIGHT_ANCHOR:String="mat.albedo_height = fma(alb, vec4(id_weight), mat.albedo_height);"
const EARTH_CORRECTION:String="""
        // R8: original alb.a, world_normal and id_weight already computed exactly above.
        // Default R5 packed control scale bits zero decode .5. Correct ONLY earth output
        // photo/normal/roughness UV to its measured 2.3m source width. No tint or alpha change.
        if (id == 1 && r8_fix_earth_uv) {
            float r8_gate = r8_soil_gate(v_vertex.xz);
            if (r8_gate > 0.0) {
                vec2 r8_uv = (id_uv + vec2(0.5)) * 2.0 - vec2(0.5);
                vec4 r8_alb = textureGrad(_texture_array_albedo, vec3(r8_uv, float(id)), id_dd.xy * 2.0, id_dd.zw * 2.0);
                vec4 r8_nrm = textureGrad(_texture_array_normal, vec3(r8_uv, float(id)), id_dd.xy * 2.0, id_dd.zw * 2.0);
                alb.rgb = mix(alb.rgb, r8_alb.rgb * _texture_color_array[id].rgb, r8_gate);
                r8_nrm.a = clamp(r8_nrm.a + _texture_roughness_mod_array[id], 0.0, 1.0);
                r8_nrm.xyz = fma(r8_nrm.xzy, vec3(2.0), vec3(-1.0));
                float r8_ao = length(r8_nrm.xyz) * 2.0 - 1.0;
                r8_ao = mix(r8_ao * r8_ao * _texture_ao_strength_array[id] + 1.0 - _texture_ao_strength_array[id], 1.0, alb.a * alb.a);
                r8_nrm.xyz = normalize(r8_nrm.xyz);
                r8_nrm.xz = rotate_vec2(r8_nrm.xz, id_cs_angle) * p_align;
                nrm.xyz = normalize(mix(nrm.xyz, r8_nrm.xyz, r8_gate));
                nrm.a = mix(nrm.a, r8_nrm.a, r8_gate);
                ao = mix(ao, r8_ao, r8_gate);
            }
        }
        """
const DISPLACEMENT_ANCHOR:String="displacement = mix(get_displacement(start_pos, scale), get_displacement(end_pos, scale * 2.0), vertex_lerp);"
const RELIEF_UNIF:String="""
uniform bool r8_apply_relief = false;
uniform bool r8_debug_displacement = false;
"""
const RELIEF_VARYING:String="\nvarying float r8_applied_displacement_y;\n"
const RELIEF_ASSIGN:String="""
            // R8: same owner mesh, earth-only actual contact mask; NEVER move XZ or collider.
            displacement = r8_apply_relief ? vec3(0.0, clamp(displacement.y, -0.02, 0.02) * r8_soil_gate(v_vertex.xz), 0.0) : vec3(0.0);
            r8_applied_displacement_y = displacement.y;
"""
const DEBUG_ANCHOR:String="AO_LIGHT_AFFECT = mat.ao_affect;"
const DEBUG_OUTPUT:String="""
    // Diagnostic ONLY, native interpolated applied vertex displacement, no PBR change when disabled.
    if (r8_debug_displacement) {
        float r8_d = clamp(r8_applied_displacement_y / 0.02, -1.0, 1.0);
        ALBEDO = vec3(0.0);
        EMISSION = vec3(max(-r8_d, 0.0), max(r8_d, 0.0), 0.025) * 2.0;
        NORMAL_MAP = vec3(0.5, 0.5, 1.0);
        ROUGHNESS = 1.0;
        SPECULAR = 0.0;
        AO = 1.0;
    }
"""
const BUFFER_HEIGHT_ANCHOR:String="float height_scale  = (_texture_displacement_array[id].y * 0.04) / (control_scale * id_scale);"
const BUFFER_CORRECTION:String="""
        // R8: correct only physical earth height sampling AFTER original id_weight.
        if (id == 1 && r8_fix_earth_uv) {
            float r8_gate = r8_soil_gate(v_vertex.xz);
            if (r8_gate > 0.0) {
                vec2 r8_uv = (id_uv + vec2(0.5)) * 2.0 - vec2(0.5);
                h = mix(h, textureLod(_texture_array_albedo, vec3(r8_uv, float(id)), 0.0).a, r8_gate);
            }
        }
        """
func patch_main(code:String,tess:bool)->Dictionary:
 if code.count(UV_UNIF)!=1 or code.count(MAIN_GROUP)!=1 or code.count(VARYING_ANCHOR)!=1 or code.count("void vertex() {")!=1 or code.count(PBR_WEIGHT_ANCHOR)!=2 or code.count(DEBUG_ANCHOR)!=1 or code.count(DISPLACEMENT_ANCHOR)!=(1 if tess else 0):return {"ok":false,"reason":"unexpected exact generated owner shader anchors","shader_sha256":code.sha256_text(),"weight_anchors":code.count(PBR_WEIGHT_ANCHOR),"displacement_anchors":code.count(DISPLACEMENT_ANCHOR)}
 var s:String=code.replace(MAIN_GROUP,MAIN_GROUP+EXTRA+(RELIEF_UNIF if tess else ""))
 if tess:s=s.replace(VARYING_ANCHOR,VARYING_ANCHOR+RELIEF_VARYING)
 s=s.replace("void vertex() {",GATE+"\nvoid vertex() {"+("\n    r8_applied_displacement_y = 0.0;" if tess else ""))
 s=s.replace(PBR_WEIGHT_ANCHOR,EARTH_CORRECTION+PBR_WEIGHT_ANCHOR)
 if tess:s=s.replace(DISPLACEMENT_ANCHOR,DISPLACEMENT_ANCHOR+RELIEF_ASSIGN);s=s.replace(DEBUG_ANCHOR,DEBUG_ANCHOR+DEBUG_OUTPUT)
 # Exact reversible text transformation proves original source PBR/control/height blend equations were not edited.
 var restored:String=s.replace(EXTRA,"").replace(RELIEF_UNIF,"").replace(RELIEF_VARYING,"").replace(GATE+"\n","").replace(EARTH_CORRECTION,"")
 if tess:restored=restored.replace("\n    r8_applied_displacement_y = 0.0;","").replace(RELIEF_ASSIGN,"").replace(DEBUG_OUTPUT,"")
 if restored!=code:return {"ok":false,"reason":"non-reversible original shader change"}
 return {"ok":true,"code":s,"base_sha256":code.sha256_text(),"patched_sha256":s.sha256_text(),"original_shader_exact_reversible":true,"earth_output_insertions":2,"original_height_weight_equations_unchanged":true,"tessellation_mask":tess,"extra_sampler_count":1}
func patch_buffer(code:String)->Dictionary:
 if code.count(UV_UNIF)!=1 or code.count(BUFFER_HEIGHT_ANCHOR)!=2 or code.count("void accumulate_material(")!=1 or code.count("void fragment() {")!=1:return {"ok":false,"reason":"unexpected exact native buffer anchors","shader_sha256":code.sha256_text(),"height_anchors":code.count(BUFFER_HEIGHT_ANCHOR)}
 # Material exposes displacement-specific custom uniforms in this group. Same names as main owner shader.
 var group:String="group_uniforms displacement;"
 if code.count(group)!=1:return {"ok":false,"reason":"exact buffer displacement uniform group"}
 var s:String=code.replace(group,group+EXTRA).replace("void accumulate_material(",GATE+"\nvoid accumulate_material(").replace(BUFFER_HEIGHT_ANCHOR,BUFFER_CORRECTION+BUFFER_HEIGHT_ANCHOR)
 var restored:String=s.replace(EXTRA,"").replace(GATE+"\n","").replace(BUFFER_CORRECTION,"")
 if restored!=code:return {"ok":false,"reason":"non-reversible exact original buffer shader"}
 return {"ok":true,"code":s,"base_sha256":code.sha256_text(),"patched_sha256":s.sha256_text(),"original_shader_exact_reversible":true,"earth_height_insertions_after_original_weight":2,"extra_sampler_count":1}
