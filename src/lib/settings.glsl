// Player options. The menu layout is in shaders.properties, the names in lang/en_us.lang.
#define ECLIPSE            // The sun is a black disc with a burning ring
#define BLOOD_MOON         // Every full moon rises red
#define CLOUDS
#define VOLUMETRIC_LIGHT
#define VL_STEPS 14        // [8 14 20 32]
#define FOG_DENSITY 1.0    // [0.0 0.25 0.5 0.75 1.0 1.25 1.5 2.0]
#define SHADOWS
#define SHADOW_SAMPLES 8   // [4 8 16]
#define SSAO
#define REFLECTIONS
#define WAVING_PLANTS
#define HELD_LIGHT
#define TORCH_STRENGTH 1.0 // [0.5 0.75 1.0 1.25 1.5 2.0]
#define TORCH_FLICKER
#define BLOOM 1.0          // [0.0 0.5 0.75 1.0 1.25 1.5 2.0]
#define BRIGHTNESS 1.0     // [0.6 0.8 1.0 1.2 1.4 1.7 2.0]
#define NIGHT_BRIGHTNESS 1.0 // [0.5 0.75 1.0 1.5 2.0 3.0]
#define CAVE_BRIGHTNESS 1.0  // [0.0 0.5 1.0 2.0 4.0]
#define SATURATION 0.80    // [0.4 0.5 0.6 0.7 0.80 0.9 1.0 1.2]
#define VIGNETTE 1.0       // [0.0 0.5 1.0 1.5]
#define GRAIN 1.0          // [0.0 0.5 1.0 2.0]

const int   shadowMapResolution = 2048;  // [1024 2048 3072 4096]
const float shadowDistance      = 112.0; // [64.0 80.0 112.0 160.0 224.0]
const float sunPathRotation     = -35.0; // [-50.0 -35.0 -20.0 0.0 20.0 35.0]

// Iris only lists a toggle that appears in a plain #ifdef
#ifdef SHADOWS
#endif
#ifdef VOLUMETRIC_LIGHT
#endif
