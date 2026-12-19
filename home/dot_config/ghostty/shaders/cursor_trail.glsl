// Cursor trail: when the cursor jumps, a tapered smear in the cursor's color
// stretches from where it was to where it is, then shrinks into the cursor.
// Typing (a one-cell step) leaves no trail.
//
// Ghostty gives cursors as vec4(x, y, width, height) in pixels, with (x, y)
// the top-left corner in fragCoord space (y grows upward, so the cursor
// spans y - height .. y).

const float DURATION = 0.16;  // seconds for the trail to catch up
const float OPACITY = 0.65;   // trail strength at its start
const float MIN_CELLS = 1.5;  // jumps shorter than this many cells: no trail

float sdSegment(vec2 p, vec2 a, vec2 b, out float h) {
    vec2 pa = p - a, ba = b - a;
    h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-4), 0.0, 1.0);
    return length(pa - ba * h);
}

vec2 center(vec4 c) {
    return c.xy + vec2(c.z, -c.w) * 0.5;
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec4 base = texture(iChannel0, fragCoord / iResolution.xy);
    fragColor = base;

    if (iFocus == 0 || iCursorVisible.x < 0.5) return;

    float t = clamp((iTime - iTimeCursorChange) / DURATION, 0.0, 1.0);
    if (t >= 1.0) return;

    vec2 head = center(iCurrentCursor);
    vec2 from = center(iPreviousCursor);
    if (distance(head, from) < iCurrentCursor.z * MIN_CELLS) return;

    // The tail eases from the old spot toward the head.
    float ease = 1.0 - pow(1.0 - t, 3.0);
    vec2 tail = mix(from, head, ease);

    // Thick at the head (about the cursor's narrow side), thin at the tail.
    float h;
    float d = sdSegment(fragCoord, head, tail, h);
    float radius = 0.5 * min(iCurrentCursor.z, iCurrentCursor.w) * mix(1.0, 0.35, h);
    float mask = 1.0 - smoothstep(radius - 1.0, radius + 1.0, d);

    float a = mask * OPACITY * (1.0 - ease);
    fragColor.rgb = mix(base.rgb, iCurrentCursorColor.rgb, a);
    // Stay visible over the translucent background.
    fragColor.a = mix(base.a, 1.0, a);
}
