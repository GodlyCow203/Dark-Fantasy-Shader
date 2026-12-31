uniform mat4 shadowModelView, shadowProjection;
uniform sampler2DShadow shadowtex1;
const bool shadowHardwareFiltering1 = true;

vec3 distortShadow(vec3 p) { return vec3(p.xy / (length(p.xy) * 0.88 + 0.12), p.z * 0.25); }

vec3 shadowCoord(vec3 player) {
    vec3 s = (shadowModelView * vec4(player, 1.0)).xyz;
    return (shadowProjection * vec4(s, 1.0)).xyz;
}

float shadowTap(vec3 player) {
    vec3 s = shadowCoord(player);
    if (max(abs(s.x), abs(s.y)) > 0.99) return 1.0;
    s = distortShadow(s) * 0.5 + 0.5;
    return texture(shadowtex1, vec3(s.xy, s.z - 0.0004));
}

float shadowSoft(vec3 player, vec3 normal) {
    float dist = length(player);
    float fade = smoothstep(shadowDistance * 0.75, shadowDistance * 0.95, dist);
    if (fade >= 1.0) return 1.0;
    vec3 s = shadowCoord(player + normal * (0.05 + dist * 0.004));
    float r = 0.00065 * (112.0 / shadowDistance), sum = 0.0;
    for (int i = 0; i < SHADOW_SAMPLES; i++) {
        float a = float(i) * 2.39996, q = sqrt((float(i) + 0.5) / float(SHADOW_SAMPLES));
        vec3 t = distortShadow(vec3(s.xy + vec2(cos(a), sin(a)) * q * r, s.z)) * 0.5 + 0.5;
        sum += texture(shadowtex1, vec3(t.xy, t.z - 0.0002));
    }
    return mix(sum / float(SHADOW_SAMPLES), 1.0, fade);
}
