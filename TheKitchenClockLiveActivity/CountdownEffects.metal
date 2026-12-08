#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

[[ stitchable ]] half4 timerBands(float2 p, half4 color) {
    half3 ink = sin(p.y * 0.8f) > 0 ? half3(1, 0, 0.3) : half3(0, 0, 0.7);
    return half4(ink, 1) * color.a;
}

[[ stitchable ]] float2 timerWave(float2 p) {
    return p + float2(0, 4 * sin(p.x * 0.21f));
}

[[ stitchable ]] half4 timerEcho(float2 p, SwiftUI::Layer layer) {
    half4 front = layer.sample(p);
    half behind = layer.sample(p - float2(5, 3)).a;
    return front + half4(0, 0.9, 1, 1) * behind * (1 - front.a);
}

[[ stitchable ]] half4 timerChecks(float2 p) {
    float tile = floor(p.x / 5) + floor(p.y / 5);
    return fmod(tile, 2.0f) == 0 ? half4(1, 0.65, 0, 1) : half4(0.22, 0, 0.4, 1);
}
