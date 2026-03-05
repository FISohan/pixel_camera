#version 460 core
#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform sampler2D uTexture; // This will be the camera frame
uniform float uEffectEnabled; // Whether effect is enabled (0 or 1)
uniform float uPaletteColors[24]; // Palette colors (8 colors * 3 RGB values)

out vec4 fragColor;

const int PALETTE_SIZE = 8;

vec3 getPaletteColor(int index) {
    int offset = index * 3;
    return vec3(
        uPaletteColors[offset],
        uPaletteColors[offset + 1],
        uPaletteColors[offset + 2]
    );
}

void main() {
    vec2 uv = FlutterFragCoord().xy / uSize;
    
    // If effect is disabled, just return the original texture
    if (uEffectEnabled < 0.5) {
        fragColor = texture(uTexture, uv);
        return;
    }
    
    // Apply pixelation and palette effect
    vec2 res = uSize / pow(2.,1.);
    vec2 pUv = floor(uv * res) / res;
    vec4 col = texture(uTexture, pUv);
    float colG = dot(col.rgb, vec3(0.299, 0.587, 0.114));
    int index = int(floor(colG * float(PALETTE_SIZE)));
    index = clamp(index, 0, PALETTE_SIZE - 1);
    
    fragColor = vec4(getPaletteColor(index), col.a);
}
