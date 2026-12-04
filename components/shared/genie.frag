#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    float qt_Opacity;
    float progress;
    float originX;
    float originY;
    float direction;
};

layout(binding = 1) uniform sampler2D source;

float smoothClamp(float value) {
    return smoothstep(0.0, 1.0, clamp(value, 0.0, 1.0));
}

void main() {
    vec2 uv = qt_TexCoord0;
    float p = clamp(progress, 0.0, 1.0);
    bool vertical = direction < 1.5;
    bool reverse = direction == 1.0 || direction == 3.0;
    float fromOrigin = vertical
        ? (reverse ? 1.0 - uv.y : uv.y)
        : (reverse ? 1.0 - uv.x : uv.x);
    float across = vertical ? uv.x : uv.y;
    float originAcross = vertical ? originX : originY;

    // The lower part grows faster than the narrow end, producing the funnel.
    float extent = mix(0.018, 1.0, p);
    float along = fromOrigin / max(extent, 0.0001);
    float alongClamped = smoothClamp(along);
    float widthCurve = smoothstep(0.0, 0.72, alongClamped);
    float centerCurve = smoothClamp(alongClamped);
    float center = mix(originAcross, 0.5, centerCurve);
    center = mix(center, 0.5, p);
    float width = mix(0.018, 1.0, widthCurve);
    width = mix(width, 1.0, p);

    float edge = max(fwidth(across) * 2.0, 0.002);
    float insideAcross = 1.0 - smoothstep(width * 0.5, width * 0.5 + edge, abs(across - center));
    float insideExtent = 1.0 - smoothstep(extent, extent + 0.018, fromOrigin);
    float alpha = insideAcross * insideExtent;

    float sourceAcross = clamp((across - center + width * 0.5) / max(width, 0.0001), 0.0, 1.0);
    float sourceAlong = clamp(along, 0.0, 1.0);
    vec2 sourceUv;

    if (vertical) {
        sourceUv = vec2(sourceAcross, reverse ? 1.0 - sourceAlong : sourceAlong);
    } else {
        sourceUv = vec2(reverse ? 1.0 - sourceAlong : sourceAlong, sourceAcross);
    }

    fragColor = texture(source, sourceUv) * (alpha * qt_Opacity);
}
