#include "/lib/common.glsl"
#include "/lib/light.glsl"

#ifdef VSH
in vec4 mc_Entity;
in vec2 mc_midTexCoord;
out vec2 uv, lm;
out vec4 tint;
out vec3 player, normal;
flat out int id;

void main() {
    uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    lm = sat(vec3(((gl_TextureMatrix[1] * gl_MultiTexCoord1).xy - 0.03125) * 1.0667, 0.0)).xy;
    tint = gl_Color;
    normal = normalize(mat3(gbufferModelViewInverse) * (gl_NormalMatrix * gl_Normal));
    vec4 view = gl_ModelViewMatrix * gl_Vertex;
    player = viewToPlayer(view.xyz);
    id = 0;
  #if defined TERRAIN || defined WATER
    id = int(mc_Entity.x + 0.5);
    #ifdef WAVING_PLANTS
    bool top = uv.y < mc_midTexCoord.y;
    if (id == 10002 || (id == 10001 && top)) {
        vec3 wp = player + cameraPosition;
        float t = frameTimeCounter * (1.3 + 1.2 * rainStrength), g = 0.5 + 0.9 * noise(wp.xz * 0.06 + t * 0.35);
        vec3 o = vec3(sin(t * 1.7 + wp.x * 0.9 + wp.z * 0.5), 0.0, cos(t * 1.3 + wp.z * 0.8 + wp.y * 0.4)) * g * lm.y;
        player += o * (id == 10002 ? 0.025 : 0.075) * (1.0 + rainStrength);
        view = gbufferModelView * vec4(player, 1.0);
    }
    #endif
  #endif
    gl_Position = gl_ProjectionMatrix * view;
}
#endif

#ifdef FSH
#if !defined NETHER && !defined END && defined SHADOWS
#include "/lib/shadow.glsl"
#define HAS_SHADOWS
#endif
uniform sampler2D gtexture;
uniform vec4 entityColor;
uniform int heldBlockLightValue, heldBlockLightValue2;
in vec2 uv, lm;
in vec4 tint;
in vec3 player, normal;
flat in int id;

/* RENDERTARGETS: 0,1,2 */
layout(location = 0) out vec4 outColor;
layout(location = 1) out vec4 outNormal;
layout(location = 2) out vec4 outData;   // r: reflectivity, g: sky light, b: 1 = water, 0.5 = hand

float waves(vec2 p) {
    float t = frameTimeCounter;
    return noise(p * 0.55 + t * 0.35) + 0.55 * noise(p * vec2(1.3, 1.1) - t * vec2(0.5, 0.3)) + 0.22 * noise(p * 3.1 + t * 0.8);
}

void main() {
  #ifdef UNTEXTURED
    vec4 tex = tint;
  #else
    vec4 tex = texture(gtexture, uv);
    #if defined TERRAIN
    tex.rgb *= tint.rgb;
    #else
    tex *= tint;
    #endif
  #endif
  #ifdef ENTITY
    tex.rgb = mix(tex.rgb, entityColor.rgb, entityColor.a);
  #endif
  #ifndef WATER
    if (tex.a < 0.1) discard;
  #endif

    World w = getWorld();
    vec3 albedo = toLinear(tex.rgb), n = normalize(normal), wp = player + cameraPosition;
    float refl = 0.0, kind = 0.0, emit = 0.0, sky = lm.y * lm.y;
    if (dot(n, n) < 0.5) n = vec3(0.0, 1.0, 0.0);

  #ifdef WATER
    if (id == 10008) {
        if (n.y > 0.5) {
            float e = 0.12, h = waves(wp.xz);
            n = normalize(vec3(h - waves(wp.xz + vec2(e, 0.0)), e * 5.5, h - waves(wp.xz + vec2(0.0, e))));
        }
        albedo = mix(vec3(0.010, 0.022, 0.024), albedo * 0.05, 0.35);
        tex.a = 0.80; refl = 1.0; kind = 1.0;
    } else refl = 0.30;
  #endif

    float brightness = max(tex.r, max(tex.g, tex.b));
    if (id == 10010) emit = smoothstep(0.45, 0.95, brightness) * 5.0;
    if (id == 10011) emit = 0.5 + brightness * brightness * 2.4;
    if (id == 10012) emit = smoothstep(0.30, 0.95, brightness) * 2.0;
  #ifdef GLOWING
    emit = 3.0;
  #endif

  #ifdef TERRAIN
    #if !defined NETHER && !defined END
    if (wetness > 0.0) {
        float open = smoothstep(0.80, 0.95, lm.y) * wetness;
        float puddle = smoothstep(0.42, 0.62, fbm(wp.xz * 0.21)) * step(0.9, n.y);
        albedo *= 1.0 - open * (0.30 + 0.25 * puddle);
        if (id != 10001 && id != 10002) refl = open * (0.12 * step(0.5, n.y) + 0.75 * puddle);
    }
    #endif
  #endif

    vec3 light = vec3(0.0);
  #ifdef HAS_SHADOWS
    bool leafy = id == 10001 || id == 10002;
    float ndl = leafy ? 0.55 : sat(dot(n, w.lightDir));
    #ifdef PARTICLE
    ndl = 0.6;
    #endif
    if (ndl > 0.0 && lm.y > 0.02 && luma(w.light) > 0.0005) {
        light += w.light * ndl * shadowSoft(player, leafy ? vec3(0.0, 0.4, 0.0) : n) * smoothstep(0.02, 0.2, lm.y);
    }
    if (leafy) light *= 1.0 + 1.1 * pow(sat(dot(normalize(player), w.lightDir)), 6.0);   // backlit leaves
  #elif !defined NETHER && !defined END
    light += w.light * sat(dot(n, w.lightDir)) * smoothstep(0.85, 0.97, lm.y);
  #endif

  #if defined NETHER || defined END
    light += w.ambient * (0.65 + 0.35 * n.y);
    #ifdef END
    light += vec3(0.30, 0.22, 0.42) * sat(dot(n, w.lightDir));
    #endif
  #else
    light += w.ambient * sky * (0.68 + 0.32 * n.y);
  #endif

    float torch = lm.x;
  #ifdef HELD_LIGHT
    float held = float(max(heldBlockLightValue, heldBlockLightValue2));
    torch = max(torch, sat((held - length(player) * 1.15) / 15.0) * (0.75 + 0.25 * sat(dot(n, -normalize(player)))));
  #endif
  #ifdef PARTICLE
    torch = min(torch, 0.80);
  #endif
    light += torchColor(torch) + caveLight();

  #ifdef TERRAIN
    float ao = tint.a;
    light *= mix(ao * ao, ao, sat(luma(light)));
  #endif

    vec3 c = albedo * light + albedo * emit;
  #ifdef WEATHER
    tex.a *= 0.32;
    c = (w.ambient * 0.9 + w.fog * 0.6 + torchColor(lm.x) * 0.5);
  #endif

    outColor = vec4(c, tex.a);
  #ifdef PARTICLE_OUT
    outNormal = vec4(0.0);
    outData = vec4(0.0);
  #else
    outNormal = vec4(n * 0.5 + 0.5, 1.0);
    #ifdef HAND
    kind = 0.5; refl = 0.0;
    #endif
    outData = vec4(refl, lm.y, kind, 1.0);
  #endif
}
#endif
