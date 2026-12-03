// ringed-planet.state.glsl — Mean-shift tracker for the moon, driven by brightness. @state 4x1
// texel 0 = (centre.x, centre.y, radius, 1) in p-space, p = (2*frag - res) / res.y.
// Sources for the retained library routines (Shader Skills, MIT):
// - shader-skills/skills/shader-art-coding/glsl/common.glsl:
//     PI
// - shader-skills/skills/shader-art-coding/glsl/color.glsl:
//     srgbToLinear, luminance

// --- common.glsl: PI ---
const float RP_PI  = 3.14159265358979;

// --- color.glsl: srgbToLinear, luminance ---
// Exact sRGB decode (EOTF): encoded [0,1] -> linear.
vec3 rp_srgbToLinear(vec3 c) {
    c = max(c, 0.0);
    return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}
// Relative luminance of linear Rec.709 / sRGB color.
float rp_luminance(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }

// --- Ringed planet ---
const int RP_GRID_X = 192;
const int RP_GRID_Y = 108;
const float RP_LEVEL_LO = 0.45;       // linear luminance fully outside the disc (its halo is dimmer than this)
const float RP_LEVEL_HI = 0.80;       // ... and fully inside
const float RP_FOLLOW = 0.35;         // temporal blend toward the new measurement
const vec2 RP_FIRST_GUESS = vec2(-0.07, 0.26);
const float RP_FIRST_WINDOW = 0.6;    // search radius on the first frame: keeps the glitter on the water out

float rp_targetMask(vec2 uv) {
    return smoothstep(RP_LEVEL_LO, RP_LEVEL_HI, rp_luminance(rp_srgbToLinear(textureLod(uPlate, uv, 1.0).rgb)));
}

vec4 update(ivec2 texel) {
    if (texel != ivec2(0, 0)) return vec4(0.0);
    float aspect = uSize.x / uSize.y;
    vec4 prev = stateAt(0);
    bool fresh = uFrame == 0 || prev.w < 0.5;
    vec2 centre = fresh ? RP_FIRST_GUESS : prev.xy;
    float radius = fresh ? RP_FIRST_WINDOW / 2.2 : prev.z;
    float cell = (2.0 * aspect / float(RP_GRID_X)) * (2.0 / float(RP_GRID_Y));
    for (int it = 0; it < 4; it++) {
        float window = max(2.2 * radius, 0.06);
        vec3 acc = vec3(0.0);
        for (int j = 0; j < RP_GRID_Y; j++) {
            for (int i = 0; i < RP_GRID_X; i++) {
                vec2 uv = (vec2(float(i), float(j)) + 0.5) / vec2(float(RP_GRID_X), float(RP_GRID_Y));
                vec2 p = (uv * 2.0 - 1.0) * vec2(aspect, 1.0);
                float w = rp_targetMask(uv) * (1.0 - smoothstep(0.9 * window, window, length(p - centre)));
                acc += vec3(p * w, w);
            }
        }
        if (acc.z < 1e-4) break;
        centre = acc.xy / acc.z;
        radius = sqrt(acc.z * cell / RP_PI);
    }
    vec3 now = vec3(centre, radius);
    return vec4(fresh ? now : mix(prev.xyz, now, RP_FOLLOW), 1.0);
}
