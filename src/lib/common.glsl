#include "/lib/settings.glsl"

uniform mat4 gbufferModelView, gbufferModelViewInverse, gbufferProjection, gbufferProjectionInverse;
uniform vec3 cameraPosition, sunPosition, shadowLightPosition, fogColor;
uniform vec4 lightningBoltPosition;
uniform ivec2 eyeBrightnessSmooth;
uniform float viewWidth, viewHeight, far, near, rainStrength, wetness, frameTimeCounter, blindness, darknessFactor, nightVision;
uniform int isEyeInWater, frameCounter, moonPhase, worldTime;
uniform sampler2D noisetex;

const int noiseTextureResolution = 256;
const float PI = 3.14159265;

float sat(float x) { return clamp(x, 0.0, 1.0); }
vec3  sat(vec3 x)  { return clamp(x, 0.0, 1.0); }
float luma(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }
vec3  toLinear(vec3 c) { return pow(max(c, 0.0), vec3(2.2)); }

float bayer4(vec2 p) {
    ivec2 i = ivec2(p) & 3;
    int m[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
    return (float(m[i.y * 4 + i.x]) + 0.5) / 16.0;
}

float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return texture(noisetex, (i + f + 0.5) / 256.0).r;
}

float noise3(vec3 p) {
    float i = floor(p.y), f = fract(p.y);
    f = f * f * (3.0 - 2.0 * f);
    return mix(noise(p.xz + i * vec2(37.0, 17.0)), noise(p.xz + (i + 1.0) * vec2(37.0, 17.0)), f);
}

float fbm(vec2 p) {
    float a = 0.5, s = 0.0;
    for (int i = 0; i < 5; i++) { s += a * noise(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p + 7.3; a *= 0.5; }
    return s;
}

vec3 toView(vec2 uv, float depth) {
    vec4 p = gbufferProjectionInverse * vec4(vec3(uv, depth) * 2.0 - 1.0, 1.0);
    return p.xyz / p.w;
}
vec3 viewToPlayer(vec3 v) { return (gbufferModelViewInverse * vec4(v, 1.0)).xyz; }
vec3 dirToWorld(vec3 v)   { return normalize(mat3(gbufferModelViewInverse) * v); }
