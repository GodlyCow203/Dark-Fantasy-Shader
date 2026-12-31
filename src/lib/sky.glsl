float stars(vec3 d) {
    vec3 p = d * 130.0, i = floor(p), f = fract(p) - 0.5;
    float h = fract(sin(dot(i, vec3(127.1, 311.7, 74.7))) * 43758.5453);
    return step(0.9965, h) * smoothstep(0.35, 0.0, length(f)) * (0.4 + 0.6 * fract(h * 9173.0));
}

// full = false leaves out disc and stars (used for reflections)
vec3 getSky(vec3 d, World w, bool full) {
#if defined NETHER
    return w.fog;
#elif defined END
    // a violet wound in the void around a dead star
    vec3 c = w.fog * 0.6;
    vec2 p = d.xz / (abs(d.y) + 0.55);
    float n = fbm(p * 2.6 + fbm(p * 1.7 + frameTimeCounter * 0.008) * 2.4);
    c += vec3(0.15, 0.045, 0.21) * pow(n, 4.0) * 1.7;
    c += vec3(0.06, 0.10, 0.13) * pow(fbm(p * 4.0 + 9.0), 5.0) * 1.2;
    float a = acos(clamp(dot(d, w.lightDir), -1.0, 1.0));
    float ring = exp(-abs(a - 0.115) * 190.0) * 3.5 + exp(-max(a - 0.115, 0.0) * 16.0) * 0.16;
    c = mix(c, vec3(0.0), smoothstep(0.115, 0.105, a)) + vec3(0.80, 0.55, 1.0) * ring;
    return full ? c + stars(d) * vec3(0.7, 0.65, 0.9) : c;
#else
    float up = sat(d.y), mu = dot(d, w.sunDir);
    float hor = exp(-up * 6.5);
    vec3 zen = vec3(0.050, 0.068, 0.084) * w.day + vec3(0.040, 0.026, 0.046) * w.dusk
             + mix(vec3(0.0035, 0.0065, 0.0140), vec3(0.014, 0.003, 0.005), w.blood) * w.night * NIGHT_BRIGHTNESS;
    zen = mix(zen, luma(zen) * vec3(0.55, 0.68, 0.70), rainStrength);
    vec3 c = mix(zen, w.fog, hor);

    float clear = 1.0 - 0.95 * rainStrength;
    vec3 glow = mix(vec3(1.0, 0.20, 0.045), vec3(0.75, 0.56, 0.34), w.day) * (1.0 - w.night) * clear;
    c += glow * (pow(sat(mu * 0.5 + 0.5), 7.0) * 0.15 * (0.35 + hor) + pow(sat(mu), 60.0) * 0.22);

    float mm = dot(d, -w.sunDir);
    vec3 moonTint = mix(vec3(0.55, 0.70, 0.95), vec3(0.80, 0.055, 0.030), w.blood);
    c += moonTint * w.night * clear * (pow(sat(mm), 24.0) * 0.045 + pow(sat(mm), 220.0) * 0.14);

    float veil = 0.0; vec3 cloud = vec3(0.0);
  #ifdef CLOUDS
    if (d.y > 0.0) {
        vec2 p = d.xz / (d.y + 0.16) * 1.55 + cameraPosition.xz * 0.0006 + frameTimeCounter * vec2(0.010, 0.004);
        float warp = fbm(p * 0.6 + 3.0);
        vec2 q = p + warp * 1.3;
        float n = fbm(q);
        vec2 toL = w.lightDir.xz * 0.22;
        float shade = sat(0.42 + (n - fbm(q + toL)) * 4.5);
        float cover = mix(0.43, 0.18, rainStrength);
        veil = smoothstep(cover, cover + 0.30, n) * smoothstep(0.0, 0.13, d.y);
        float ml = max(dot(d, w.lightDir), 0.0);
        vec3 dark = mix(zen, w.fog, 0.40) * 0.42;
        vec3 lit = w.ambient * 0.62 + w.light * (0.12 + 0.42 * pow(ml, 10.0));
        cloud = mix(dark, lit, shade * shade * (1.0 - 0.35 * veil));
        cloud += w.light * 0.55 * pow(ml, 40.0) * (1.0 - veil);
        cloud += vec3(0.5, 0.6, 0.85) * w.flash * n * 1.4;
    }
  #endif

    if (full) {
        c += stars(d) * w.night * (1.0 - 0.7 * w.blood) * clear * smoothstep(0.02, 0.3, d.y) * vec3(0.55, 0.62, 0.75);
        float a = acos(clamp(mu, -1.0, 1.0));
        vec3 disc = mix(vec3(1.0, 0.24, 0.05), vec3(1.0, 0.52, 0.20), w.day * 0.8);
        float vis = clear * smoothstep(-0.10, 0.0, d.y);
    #ifdef ECLIPSE
        vec3 side = normalize(cross(w.sunDir, vec3(0.0, 0.0, 1.0)));
        float th = atan(dot(d, cross(w.sunDir, side)), dot(d, side));
        float flame = noise(vec2((th + PI) * 5.09, frameTimeCounter * 0.35)) * noise(vec2((th + PI) * 2.23 + 40.0, frameTimeCounter * 0.2));
        float R = 0.070, o = max(a - R, 0.0);
        float ring = exp(-abs(a - R) * 230.0) * 9.0 + exp(-o * (58.0 - 48.0 * flame)) * 1.5;
        float hole = smoothstep(R, R - 0.004, a);
        c = mix(c, vec3(0.002), hole * vis);
        c += disc * ring * vis * (1.0 - hole * 0.92);
        veil *= 1.0 - smoothstep(R * 1.8, R, a) * clear;
    #else
        c += disc * smoothstep(0.040, 0.034, a) * 7.0 * vis;
    #endif
        float b = acos(clamp(mm, -1.0, 1.0));
        vec3 q = (d + w.sunDir) * 26.0;
        float craters = 0.45 + 0.75 * noise3(q * 1.4 + 11.0) * (0.5 + noise3(q * 3.7));
        c = mix(c, moonTint * craters * 0.95, smoothstep(0.078, 0.074, b) * w.night * clear);
        veil *= 1.0 - 0.6 * smoothstep(0.12, 0.07, b) * w.night * clear;
    }
    return mix(c, cloud, veil * 0.93);
#endif
}
