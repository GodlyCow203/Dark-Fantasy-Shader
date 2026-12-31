// Applies the blurred occlusion and paints the sky.
#include "/lib/common.glsl"
#include "/lib/light.glsl"
#include "/lib/sky.glsl"
uniform sampler2D colortex0, colortex4, depthtex0;
in vec2 uv;
/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 o;
float linDepth(float d) { return -toView(uv, d).z; }
void main() {
    float d = texture(depthtex0, uv).r;
    if (d >= 1.0) {
        o = vec4(getSky(dirToWorld(toView(uv, 1.0)), getWorld(), true), 1.0);
        return;
    }
    vec3 c = texture(colortex0, uv).rgb;
  #ifdef SSAO
    vec2 px = 1.0 / vec2(viewWidth, viewHeight);
    float z = linDepth(d), sum = 0.0, wsum = 1e-4;
    for (int x = -2; x < 2; x++) for (int y = -2; y < 2; y++) {
        vec2 t = uv + vec2(x, y) * px;
        float k = exp(-abs(linDepth(texture(depthtex0, t).r) - z) * 3.0 / (1.0 + z * 0.1));
        sum += texture(colortex4, t).r * k; wsum += k;
    }
    float ao = sum / wsum;
    c *= mix(ao, 1.0, sat(luma(c) * 0.9));   // bright surfaces keep their light
  #endif
    o = vec4(c, 1.0);
}
