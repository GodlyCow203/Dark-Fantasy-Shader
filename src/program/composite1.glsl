// Averages the 4x4 dither of the fog without bleeding over edges, then applies it.
#include "/lib/common.glsl"
uniform sampler2D colortex0, colortex3, depthtex0;
in vec2 uv;
/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 o;
void main() {
    vec2 px = 1.0 / vec2(viewWidth, viewHeight);
    float z = -toView(uv, texture(depthtex0, uv).r).z, ws = 1e-4;
    vec4 f = vec4(0.0);
    for (int x = -2; x < 2; x++) for (int y = -2; y < 2; y++) {
        vec2 t = uv + vec2(x, y) * px;
        float k = exp(-abs(-toView(t, texture(depthtex0, t).r).z - z) * 2.0 / (1.0 + z * 0.15)) + 1e-5;
        f += texture(colortex3, t) * k; ws += k;
    }
    f /= ws;
    o = vec4(max(texture(colortex0, uv).rgb * f.a + f.rgb, 0.0), 1.0);
}
