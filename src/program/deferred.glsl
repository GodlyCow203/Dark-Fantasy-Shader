// Ambient occlusion, dithered in a 4x4 pattern that deferred1 blurs away.
#include "/lib/common.glsl"
uniform sampler2D colortex1, depthtex0;
in vec2 uv;
/* RENDERTARGETS: 4 */
layout(location = 0) out vec4 o;
void main() {
    float ao = 1.0, d = texture(depthtex0, uv).r;
  #ifdef SSAO
    vec3 nw = texture(colortex1, uv).rgb;
    if (d < 1.0 && d > 0.56 && dot(nw, nw) > 0.01) {
        vec3 v = toView(uv, d), n = normalize(mat3(gbufferModelView) * (nw * 2.0 - 1.0));
        float rot = bayer4(gl_FragCoord.xy), occ = 0.0;
        float r = min(1.3 * gbufferProjection[1][1] * 0.5 / -v.z, 0.22);
        for (int i = 0; i < 8; i++) {
            float a = (float(i) + rot) * 2.39996, q = sqrt((float(i) + rot) / 8.0);
            vec2 t = uv + vec2(cos(a) * viewHeight / viewWidth, sin(a)) * q * r;
            vec3 s = toView(t, texture(depthtex0, t).r) - v;
            float l = length(s) + 1e-4;
            occ += sat(dot(s / l, n) - 0.08) * smoothstep(1.9, 0.3, l);
        }
        ao = sat(1.0 - occ / 8.0 * 2.1);
        ao = mix(ao, 1.0, smoothstep(40.0, 80.0, -v.z));
    }
  #endif
    o = vec4(ao);
}
