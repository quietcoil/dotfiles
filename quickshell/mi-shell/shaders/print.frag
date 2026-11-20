// print.frag — dibuja el fondo como una impresora 3D (modules/Wallpaper.qml).
//  fase 1 (0 … outlineShare): el contorno, trazo a trazo, en el orden de la textura "order"
//  fase 2 (outlineShare … 1): relleno que crece desde esas líneas hacia fuera, en anillos,
//                             en el mismo orden en que se trazó la silueta
//  en el frente de dibujo, la "boquilla": unas celdas en rojo
// Compilar:  /usr/lib/qt6/bin/qsb --qt6 -o print.qsb print.frag   (si cambias el shader, Qt puede
// recordar la versión vieja hasta reiniciar el shell: qs -c mi-shell kill y volver a abrirlo)
#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;       // 0 … 1
    float outlineShare;   // parte del tiempo para el contorno (p. ej. 0.35)
    vec4 accent;          // color de la boquilla
};
layout(binding = 1) uniform sampler2D source;   // imagen nueva
layout(binding = 2) uniform sampler2D order;    // R,G = cuándo (16 bits), B = es contorno

void main() {
    vec2 uv = qt_TexCoord0;
    vec4 col = texture(source, uv);

    float shown = 0.0;
    float nozzle = 0.0;

    vec4 o = texture(order, uv);
    float t = (floor(o.r * 255.0 + 0.5) * 256.0 + floor(o.g * 255.0 + 0.5)) / 65535.0;

    if (o.b > 0.5) {
        // ── fase 1: contorno ──
        float p1 = progress / outlineShare;
        if (t <= p1) {
            shown = 1.0;
            if (p1 < 1.0 && p1 - t < 0.006) nozzle = 1.0;
        }
    } else {
        // ── fase 2: relleno ──
        float q = (progress - outlineShare) / (1.0 - outlineShare);
        if (q > 0.0 && t <= q) {
            shown = 1.0;
            if (q < 1.0 && q - t < 0.004) nozzle = 1.0;
        }
    }

    vec4 outc = mix(col, accent, nozzle);
    fragColor = outc * shown * qt_Opacity;
}
