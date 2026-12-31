// Reflections go straight into the color; fog and light shafts into colortex3 at a 4x4 dither.
#include "/lib/common.glsl"
#include "/lib/light.glsl"
#include "/lib/sky.glsl"
#if !defined NETHER && !defined END && defined SHADOWS && defined VOLUMETRIC_LIGHT
#include "/lib/shadow.glsl"
#define HAS_SHAFTS
#endif
uniform sampler2D colortex0, colortex1, colortex2, depthtex0;
in vec2 uv;
/* RENDERTARGETS: 0,3 */
layout(location = 0) out vec4 outColor;
layout(location = 1) out vec4 outFog;    // rgb: light added, a: how much of the scene is left

vec3 reflection(vec3 v, vec3 n, float skyLight, World w) {
    vec3 r = reflect(normalize(v), n);
    vec3 rw = dirToWorld(r);
    rw.y = abs(rw.y);
    vec3 res = getSky(rw, w, false) * smoothstep(0.3, 0.95, skyLight);
    float stp = 0.35 + -v.z * 0.02;
    vec3 p = v + r * stp * bayer4(gl_FragCoord.xy);
    for (int i = 0; i < 26; i++) {
        p += r * stp; stp *= 1.17;
        vec4 q = gbufferProjection * vec4(p, 1.0);
        vec3 s = q.xyz / q.w * 0.5 + 0.5;
        if (q.w < 0.0 || any(greaterThan(abs(s.xy - 0.5), vec2(0.5)))) break;
        float d = texture(depthtex0, s.xy).r;
        if (d < s.z && d > 0.56) {
            if (toView(s.xy, d).z - p.z < stp * 2.0 + 0.5) {
                vec2 e = smoothstep(vec2(0.5), vec2(0.38), abs(s.xy - 0.5));
                res = mix(res, texture(colortex0, s.xy).rgb, e.x * e.y);
            }
            break;
        }
    }
    return res;
}

void main() {
    float d = texture(depthtex0, uv).r;
    vec3 c = texture(colortex0, uv).rgb, v = toView(uv, d), player = viewToPlayer(v);
    vec3 dir = normalize(player - gbufferModelViewInverse[3].xyz);
    vec4 data = texture(colortex2, uv);
    World w = getWorld();

  #ifdef REFLECTIONS
    if (data.r > 0.01 && d < 1.0 && isEyeInWater == 0) {
        vec3 n = normalize(mat3(gbufferModelView) * (texture(colortex1, uv).rgb * 2.0 - 1.0));
        float f = pow(1.0 - sat(dot(n, -normalize(v))), 4.0);
        c = mix(c, reflection(v, n, data.g, w), data.r * (0.06 + 0.90 * f));
    }
  #endif

    float dist = d >= 1.0 ? far : length(player);
    float eyeSky = float(eyeBrightnessSmooth.y) / 240.0;
    float T = 1.0;
    vec3 L = vec3(0.0);

    if (isEyeInWater == 1) {
        T = exp(-dist * 0.085);
        L = (vec3(0.036, 0.100, 0.092) * (0.15 + luma(w.ambient) * 4.0) * (0.2 + 0.8 * eyeSky)) * (1.0 - T);
    } else if (isEyeInWater == 2) {
        T = exp(-dist * 1.8); L = vec3(1.6, 0.32, 0.03) * (1.0 - T);
    } else if (isEyeInWater == 3) {
        T = exp(-dist * 1.2); L = vec3(0.35, 0.42, 0.48) * (1.0 - T);
    } else {
    #if defined NETHER || defined END
      #ifdef NETHER
        float k = 0.016;
      #else
        float k = d >= 1.0 ? 0.0 : 0.006;
      #endif
        T = exp(-dist * k * FOG_DENSITY);
        L = w.fog * (1.0 - T);
        float edge = d >= 1.0 ? 0.0 : smoothstep(far * 0.70, far * 0.98, length(player.xz));
        T *= 1.0 - edge; L = mix(L, w.fog, edge);
    #else
        const int N = VL_STEPS;
        float reach = min(dist, 150.0), jitter = bayer4(gl_FragCoord.xy);
        float mu = dot(dir, w.lightDir);
        float phase = 0.10 + 0.55 * pow(sat(mu * 0.5 + 0.5), 5.0) + 0.75 * pow(sat(mu), 28.0);
        vec3 amb = w.fog * mix(0.04, 1.0, eyeSky);
        float before = 0.0, base = (0.0022 + 0.0085 * rainStrength + 0.0030 * (w.night + w.dusk)) * FOG_DENSITY;
        for (int i = 0; i < N; i++) {
            float x = (float(i) + jitter) / float(N);
            float t = reach * x * x, ds = reach * (2.0 * x) / float(N);
            vec3 p = player * 0.0 + dir * t, wp = p + cameraPosition;
            float low = exp(-max(wp.y - 63.0, 0.0) / 11.0);
            float wisps = noise3(wp * vec3(0.045, 0.09, 0.045) + frameTimeCounter * vec3(0.10, 0.0, 0.05));
            float dens = base + (0.022 * low * smoothstep(0.30, 0.80, wisps) * (1.0 + 0.6 * (w.night + w.dusk)) + 0.004 * low) * FOG_DENSITY * mix(0.25, 1.0, eyeSky);
            float a = exp(-dens * ds);
            vec3 s = amb;
          #ifdef HAS_SHAFTS
            float sh = length(p) < shadowDistance * 0.9 ? shadowTap(p) : eyeSky;
            s += w.light * phase * sh;
          #else
            s += w.light * phase * 0.3 * eyeSky;
          #endif
            L += T * (1.0 - a) * s;
            T *= a;
        }
        if (d >= 1.0) {   // keep the sky readable above the horizon
            float k = mix(0.16, 1.0, exp(-max(dir.y, 0.0) * 9.0));
          #ifdef ECLIPSE
            k *= 1.0 - 0.93 * smoothstep(0.076, 0.068, acos(clamp(dot(dir, w.sunDir), -1.0, 1.0))) * (1.0 - rainStrength);
          #endif
            L *= k; T = mix(1.0, T, k);
        }
        // distant fog closes in and hides the edge of the world
        if (d < 1.0) {
            float far1 = 1.0 - exp(-pow(max(dist - 24.0, 0.0) * 0.0062 * FOG_DENSITY * (1.0 + 1.2 * rainStrength), 1.4));
            float edge = smoothstep(far * 0.70, far * 0.97, length(player.xz));
            float k = max(far1 * 0.92, edge) * mix(0.35, 1.0, eyeSky);
            vec3 horizon = getSky(normalize(vec3(dir.x, max(dir.y, 0.0) * 0.5 + 0.015, dir.z)), w, false);
            L = mix(L, horizon, k); T *= 1.0 - k;
        }
    #endif
    }
    float blind = max(blindness, darknessFactor);
    if (blind > 0.0) { float k = exp(-dist * 0.45 * blind); T *= k; L *= k; }

    outColor = vec4(c, 1.0);
    outFog = vec4(L, T);
}
