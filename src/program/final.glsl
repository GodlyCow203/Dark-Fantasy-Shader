// Bloom, exposure, film curve and grade.
#include "/lib/common.glsl"
#include "/lib/light.glsl"
uniform sampler2D colortex0;
const bool colortex0MipmapEnabled = true;
in vec2 uv;
layout(location = 0) out vec4 o;

/*
const int colortex0Format = RGBA16F;
const int colortex1Format = RGBA16;
const int colortex2Format = RGBA8;
const int colortex3Format = RGBA16F;
const int colortex4Format = R8;
*/

// smooth B-spline lookup, so low mip levels do not look blocky
vec3 blurLod(vec2 p, float lod) {
    vec2 size = vec2(textureSize(colortex0, int(lod)));
    p = p * size - 0.5;
    vec2 i = floor(p), f = p - i, f2 = f * f, f3 = f2 * f;
    vec2 w0 = (1.0 - f) * (1.0 - f) * (1.0 - f) / 6.0, w1 = (4.0 - 6.0 * f2 + 3.0 * f3) / 6.0, w3 = f3 / 6.0, w2 = 1.0 - w0 - w1 - w3;
    vec2 g0 = w0 + w1, g1 = w2 + w3, a = (i - 0.5 + w1 / g0) / size, b = (i + 1.5 + w3 / g1) / size;
    vec3 c = textureLod(colortex0, a, lod).rgb * g0.x * g0.y + textureLod(colortex0, vec2(b.x, a.y), lod).rgb * g1.x * g0.y
           + textureLod(colortex0, vec2(a.x, b.y), lod).rgb * g0.x * g1.y + textureLod(colortex0, b, lod).rgb * g1.x * g1.y;
    return min(c, vec3(12.0));
}

vec3 film(vec3 x) { return sat((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14)); }

void main() {
    vec3 c = textureLod(colortex0, uv, 0.0).rgb;
    if (BLOOM > 0.0) {
        vec3 b = blurLod(uv, 2.0) * 0.30 + blurLod(uv, 3.0) * 0.26 + blurLod(uv, 4.0) * 0.20 + blurLod(uv, 5.0) * 0.14 + blurLod(uv, 6.0) * 0.10;
        float l = luma(b);
        c = mix(c, b, 0.10 * min(BLOOM, 1.0)) + b * smoothstep(0.15, 1.6, l) * 0.34 * BLOOM;
    }
    // eyes adapt a little to caves and night
    float eye = float(eyeBrightnessSmooth.y) / 240.0;
    World w = getWorld();
    float dark = 1.0 - eye * (1.0 - 0.75 * w.night);
  #if defined NETHER || defined END
    dark = 0.5;
  #endif
    c *= BRIGHTNESS * mix(1.05, 1.75, dark);

    c = film(c);
    float l = luma(c);
    // muted, but fire and blood keep their color
    float warm = sat((c.r - max(c.g, c.b)) * 3.0);
    c = mix(vec3(l), c, SATURATION * mix(0.82, 1.22, warm));
    c *= mix(vec3(0.88, 1.00, 1.10), vec3(1.05, 1.00, 0.91), smoothstep(0.02, 0.55, l));
    c = pow(sat(c), vec3(1.0 / 2.2));
    c = mix(c, c * c * (3.0 - 2.0 * c), 0.28);

    vec2 q = uv - 0.5;
    c *= 1.0 - VIGNETTE * 0.62 * smoothstep(0.12, 0.62, dot(q, q) * 1.35);
    float g = fract(sin(dot(gl_FragCoord.xy + float(frameCounter % 64) * 7.13, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
    c += g * (0.004 + 0.022 * GRAIN * (1.0 - l));
    o = vec4(sat(c), 1.0);
}
