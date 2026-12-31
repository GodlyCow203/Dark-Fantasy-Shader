// The palette of the pack. Every light, fog and sky color comes from here. Values are linear.

struct World {
    vec3 sunDir, lightDir;   // world space
    vec3 light;              // sun or moon, unshadowed
    vec3 ambient;            // open sky
    vec3 fog;                // color of far fog
    float day, dusk, night, blood, flash;
};

World getWorld() {
    World w;
    w.sunDir = dirToWorld(sunPosition);
    w.lightDir = dirToWorld(shadowLightPosition);
    w.flash = 0.0; w.blood = 0.0; w.day = 0.0; w.dusk = 0.0; w.night = 0.0;

#if defined NETHER
    w.light = vec3(0.0);
    vec3 biome = toLinear(fogColor);
    biome /= max(max(biome.r, max(biome.g, biome.b)), 0.02);
    w.ambient = mix(vec3(0.30, 0.085, 0.045), biome * 0.20, 0.4);
    w.fog = mix(vec3(0.13, 0.020, 0.008), biome * 0.07, 0.45);
#elif defined END
    w.lightDir = normalize(vec3(0.35, 0.62, -0.7));
    w.light = vec3(0.0);
    w.ambient = vec3(0.17, 0.14, 0.23);
    w.fog = vec3(0.022, 0.014, 0.034);
#else
    float h = w.sunDir.y;
    w.day = smoothstep(0.03, 0.46, h);
    w.night = smoothstep(0.02, -0.18, h);
    w.dusk = sat(1.0 - w.day - w.night);
  #ifdef BLOOD_MOON
    w.blood = moonPhase == 0 ? w.night : 0.0;
  #endif

    vec3 sun = mix(vec3(2.1, 0.46, 0.13), vec3(2.05, 1.55, 0.98), smoothstep(0.06, 0.55, h)) * smoothstep(-0.03, 0.06, h);
    vec3 moon = mix(vec3(0.15, 0.225, 0.36), vec3(0.42, 0.065, 0.045), w.blood) * smoothstep(-0.03, -0.12, h) * NIGHT_BRIGHTNESS;
    w.light = sun + moon;

    vec3 nightAmb = mix(vec3(0.026, 0.042, 0.074), vec3(0.058, 0.020, 0.024), w.blood) * NIGHT_BRIGHTNESS;
    w.ambient = vec3(0.175, 0.210, 0.235) * w.day + vec3(0.17, 0.115, 0.135) * w.dusk + nightAmb * w.night;

    vec3 nightFog = mix(vec3(0.017, 0.029, 0.050), vec3(0.060, 0.012, 0.012), w.blood) * NIGHT_BRIGHTNESS;
    w.fog = vec3(0.145, 0.142, 0.124) * w.day + vec3(0.170, 0.058, 0.036) * w.dusk + nightFog * w.night;

    // storms: the sun dies, everything turns slate green
    float grey = luma(w.fog);
    w.light *= 1.0 - 0.93 * rainStrength;
    w.ambient = mix(w.ambient, luma(w.ambient) * vec3(0.52, 0.64, 0.66), rainStrength);
    w.fog = mix(w.fog, grey * vec3(0.42, 0.52, 0.53), rainStrength);
    w.flash = lightningBoltPosition.w * (0.6 + 0.4 * sin(frameTimeCounter * 55.0));
    w.ambient += vec3(0.55, 0.68, 0.95) * w.flash;
    w.fog += vec3(0.16, 0.20, 0.28) * w.flash;
#endif
    return w;
}

vec3 torchColor(float level) {
    float l = level * level;
    float k = l * level * 1.10 + pow(level, 12.0) * 0.7;
#ifdef TORCH_FLICKER
    k *= 0.93 + 0.14 * noise(vec2(frameTimeCounter * 5.0, 3.5));
#endif
    return mix(vec3(1.0, 0.27, 0.055), vec3(1.0, 0.47, 0.17), l) * k * 1.7 * TORCH_STRENGTH;
}

vec3 caveLight() { return vec3(0.0045, 0.0055, 0.0080) * CAVE_BRIGHTNESS + nightVision * vec3(0.16, 0.19, 0.22); }
