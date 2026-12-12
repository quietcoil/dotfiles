// print.frag — draws the wallpaper like a 3D printer (modules/Wallpaper.qml).
//  phase 1 (0 … outlineShare): the outline, stroke by stroke, in the order of the "order" texture
//  phase 2 (outlineShare … 1): a fill growing outward from those lines, in rings,
//                              in the same order the outline was traced
//  on the drawing front, the "nozzle": a few red cells
// Compile:  /usr/lib/qt6/bin/qsb --qt6 -o print.qsb print.frag   (after changing the shader, Qt may
// keep the old version until the shell restarts: qs -c mi-shell kill and start it again)
#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;       // 0 … 1
    float outlineShare;   // share of the time for the outline (e.g. 0.35)
    vec4 accent;          // nozzle color
};
layout(binding = 1) uniform sampler2D source;   // the new image
layout(binding = 2) uniform sampler2D order;    // R,G = when (16 bits), B = is outline

void main() {
    vec2 uv = qt_TexCoord0;
    vec4 col = texture(source, uv);

    float shown = 0.0;
    float nozzle = 0.0;

    vec4 o = texture(order, uv);
    float t = (floor(o.r * 255.0 + 0.5) * 256.0 + floor(o.g * 255.0 + 0.5)) / 65535.0;

    if (o.b > 0.5) {
        // ── phase 1: outline ──
        float p1 = progress / outlineShare;
        if (t <= p1) {
            shown = 1.0;
            if (p1 < 1.0 && p1 - t < 0.006) nozzle = 1.0;
        }
    } else {
        // ── phase 2: fill ──
        float q = (progress - outlineShare) / (1.0 - outlineShare);
        if (q > 0.0 && t <= q) {
            shown = 1.0;
            if (q < 1.0 && q - t < 0.004) nozzle = 1.0;
        }
    }

    vec4 outc = mix(col, accent, nozzle);
    fragColor = outc * shown * qt_Opacity;
}
