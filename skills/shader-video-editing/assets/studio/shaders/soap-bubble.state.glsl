// soap-bubble.state.glsl — Mean-shift tracker for the balloon, driven by a colour key. @state 4x1
// texel 0 = (centre.x, centre.y, radius, 1) in p-space, p = (2*frag - res) / res.y.
// Sources for the retained library routines (Shader Skills, MIT):
// - shader-skills/skills/shader-art-coding/glsl/common.glsl:
//     PI, TAU
// - shader-skills/skills/shader-art-coding/glsl/color.glsl:
//     srgbToLinear, linearSrgbToOklab

// --- common.glsl: PI, TAU ---
const float SB_PI  = 3.14159265358979;
const float SB_TAU = 6.28318530717959;

// --- color.glsl: srgbToLinear, linearSrgbToOklab ---
// Exact sRGB decode (EOTF): encoded [0,1] -> linear.
vec3 sb_srgbToLinear(vec3 c) {
    c = max(c, 0.0);
    return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}
// Linear sRGB -> Oklab (L in [0,1], a/b around [-0.4, 0.4]). Matrices from Bjorn Ottosson (public domain / MIT).
vec3 sb_linearSrgbToOklab(vec3 c) {
    vec3 lms = c * mat3(0.4122214708, 0.5363325363, 0.0514459929,
                        0.2119034982, 0.6806995451, 0.1073969566,
                        0.0883024619, 0.2817188376, 0.6299787005);
    lms = sign(lms) * pow(abs(lms), vec3(1.0 / 3.0));
    return lms * mat3(0.2104542553, 0.7936177850, -0.0040720468,
                      1.9779984951, -2.4285922050, 0.4505937099,
                      0.0259040371, 0.7827717662, -0.8086757660);
}

// --- Soap bubble ---
const int SB_GRID_X = 128;
const int SB_GRID_Y = 72;
const float SB_KEY_HUE = 0.50;        // Oklab hue of the balloon, radians
const float SB_KEY_HUE_WIDTH = 0.40;
const float SB_KEY_CHROMA_LO = 0.10;  // the pink of the horizon stays below this
const float SB_KEY_CHROMA_HI = 0.16;
const float SB_FOLLOW = 0.4;          // temporal blend toward the new measurement
const vec2 SB_FIRST_GUESS = vec2(0.05, 0.30);
const float SB_FIRST_WINDOW = 0.75;   // search radius on the first frame

float sb_targetMask(vec2 uv) {
    vec3 lab = sb_linearSrgbToOklab(sb_srgbToLinear(textureLod(uPlate, uv, 2.0).rgb));
    float d = abs(atan(lab.z, lab.y) - SB_KEY_HUE);
    d = min(d, SB_TAU - d);
    return (1.0 - smoothstep(0.6 * SB_KEY_HUE_WIDTH, SB_KEY_HUE_WIDTH, d)) * smoothstep(SB_KEY_CHROMA_LO, SB_KEY_CHROMA_HI, length(lab.yz));
}

vec4 update(ivec2 texel) {
    if (texel != ivec2(0, 0)) return vec4(0.0);
    float aspect = uSize.x / uSize.y;
    vec4 prev = stateAt(0);
    bool fresh = uFrame == 0 || prev.w < 0.5;
    vec2 centre = fresh ? SB_FIRST_GUESS : prev.xy;
    float radius = fresh ? SB_FIRST_WINDOW / 1.6 : prev.z;
    float cell = (2.0 * aspect / float(SB_GRID_X)) * (2.0 / float(SB_GRID_Y));
    for (int it = 0; it < 4; it++) {
        float window = 1.6 * radius;
        vec3 acc = vec3(0.0);
        for (int j = 0; j < SB_GRID_Y; j++) {
            for (int i = 0; i < SB_GRID_X; i++) {
                vec2 uv = (vec2(float(i), float(j)) + 0.5) / vec2(float(SB_GRID_X), float(SB_GRID_Y));
                vec2 p = (uv * 2.0 - 1.0) * vec2(aspect, 1.0);
                float w = sb_targetMask(uv) * (1.0 - smoothstep(0.9 * window, window, length(p - centre)));
                acc += vec3(p * w, w);
            }
        }
        if (acc.z < 1e-4) break;
        centre = acc.xy / acc.z;
        radius = sqrt(acc.z * cell / SB_PI);
    }
    vec3 now = vec3(centre, radius);
    return vec4(fresh ? now : mix(prev.xyz, now, SB_FOLLOW), 1.0);
}
